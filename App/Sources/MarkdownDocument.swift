import AppKit
import EmdiCore
import os

/// A markdown file, open for reading. It is never edited, saved or
/// autosaved; the only thing that changes it is the file changing on disk.
final class MarkdownDocument: NSDocument {
    // AppKit declares reading as callable from any thread, so the text sits
    // behind a lock rather than on the main actor.
    private let storage = OSAllocatedUnfairLock(initialState: "")

    nonisolated var text: String { storage.withLock { $0 } }

    override class var autosavesInPlace: Bool { false }

    override func read(from data: Data, ofType typeName: String) throws {
        let text = TextDecoding.text(from: data)
        storage.withLock { $0 = text }
    }

    override func data(ofType typeName: String) throws -> Data {
        throw CocoaError(.featureUnsupported)
    }

    override func makeWindowControllers() {
        addWindowController(ViewerWindowController(document: self))
    }

    private var viewer: ViewerWindowController? { windowControllers.first as? ViewerWindowController }

    /// The file changed on disk, or the user asked to reload.
    func reloadFromDisk() {
        guard let url = fileURL, let data = try? Data(contentsOf: url) else { return }
        let fresh = TextDecoding.text(from: data)
        fileModificationDate = (try? url.resourceValues(forKeys: [.contentModificationDateKey]))?.contentModificationDate
        guard fresh != text else { return }
        storage.withLock { $0 = fresh }
        viewer?.documentChanged()
    }

    // Finder moved or renamed the file: follow it. AppKit may set this off
    // the main thread, so the window hears of it on the next main turn.
    override var fileURL: URL? {
        didSet {
            // Being given its first address is opening, not moving.
            guard oldValue != nil, fileURL != oldValue else { return }
            Task { @MainActor [weak self] in self?.viewer?.documentMoved() }
        }
    }

    // A viewer has nothing to save, so nothing is ever "edited".
    override var isDocumentEdited: Bool { false }
    override func updateChangeCount(_ change: NSDocument.ChangeType) {}
}

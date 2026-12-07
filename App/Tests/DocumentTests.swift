import AppKit
import EmdiCore
import Testing
@testable import Emdi

/// A file opened the way the app opens one: an NSDocument with its window
/// (never put on screen here), following the file as it changes on disk.
@MainActor
@Suite(.serialized)
struct DocumentTests {
    /// A markdown file of the test's own, in a folder removed afterwards.
    final class Scratch {
        let folder: URL
        let file: URL

        init(_ text: String) throws {
            folder = FileManager.default.temporaryDirectory.appendingPathComponent("emdi-tests-\(UUID().uuidString)")
            try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
            file = folder.appendingPathComponent("notes.md")
            try Data(text.utf8).write(to: file)
        }

        deinit { try? FileManager.default.removeItem(at: folder) }
    }

    func open(_ scratch: Scratch) throws -> MarkdownDocument {
        let document = try MarkdownDocument(contentsOf: scratch.file, ofType: "net.daringfireball.markdown")
        document.makeWindowControllers()
        return document
    }

    @Test func aFileOpensInOneWindowNamedForIt() throws {
        let scratch = try Scratch("# Hello")
        let document = try open(scratch)
        defer { document.close() }
        #expect(document.text == "# Hello")
        #expect(document.windowControllers.count == 1)
        let window = try #require(document.windowControllers.first?.window)
        #expect(window.representedURL == scratch.file || document.fileURL == scratch.file)
        #expect(!document.isDocumentEdited)
    }

    @Test func aFileRewrittenInPlaceIsReadAgain() async throws {
        let scratch = try Scratch("# Before")
        let document = try open(scratch)
        defer { document.close() }
        let handle = try FileHandle(forWritingTo: scratch.file)
        try handle.truncate(atOffset: 0)
        try handle.write(contentsOf: Data("# After, in place".utf8))
        try handle.close()
        #expect(try await eventually { document.text == "# After, in place" })
    }

    /// How editors and git save: a new file renamed over the old one, twice,
    /// so the watch has to survive losing the file it was watching.
    @Test func aFileReplacedByAnAtomicSaveIsReadAgain() async throws {
        let scratch = try Scratch("# Before")
        let document = try open(scratch)
        defer { document.close() }
        try Data("# After".utf8).write(to: scratch.file, options: .atomic)
        #expect(try await eventually { document.text == "# After" })
        try Data("# And again".utf8).write(to: scratch.file, options: .atomic)
        #expect(try await eventually { document.text == "# And again" })
    }

    @Test func aDeletedFileKeepsWhatWasRead() async throws {
        let scratch = try Scratch("# Still here")
        let document = try open(scratch)
        defer { document.close() }
        try FileManager.default.removeItem(at: scratch.file)
        try await Task.sleep(for: .milliseconds(500))
        #expect(document.text == "# Still here")
        // And it is picked up again if it comes back soon.
        try Data("# Back".utf8).write(to: scratch.file)
        #expect(try await eventually { document.text == "# Back" })
    }

    @Test func aDocumentIsNeverWritten() throws {
        let scratch = try Scratch("# Read only")
        let document = try open(scratch)
        defer { document.close() }
        #expect(throws: (any Error).self) { try document.data(ofType: "net.daringfireball.markdown") }
        document.updateChangeCount(.changeDone)
        #expect(!document.isDocumentEdited)
        #expect(!MarkdownDocument.autosavesInPlace)
    }
}

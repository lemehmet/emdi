import Foundation

/// Tells its owner when a file's contents change on disk, so the window
/// shows what an editor or `git checkout` just wrote.
///
/// Editors rarely write in place: they write a new file and rename it over
/// the old one, which leaves a watch on the old file watching nothing. A
/// rename or delete therefore re-opens the path, waiting briefly for the new
/// file to appear.
@MainActor
final class FileWatcher {
    private let url: URL
    private let onChange: @MainActor () -> Void
    private var source: (any DispatchSourceFileSystemObject)?
    private var pending: DispatchWorkItem?
    private var stopped = false

    init(url: URL, onChange: @escaping @MainActor () -> Void) {
        self.url = url
        self.onChange = onChange
        watch(attempt: 0)
    }

    func stop() {
        stopped = true
        pending?.cancel()
        source?.cancel()
        source = nil
    }

    private func watch(attempt: Int) {
        guard !stopped else { return }
        let descriptor = open(url.path, O_EVTONLY)
        guard descriptor >= 0 else {
            // Mid-save the path can be missing for a moment. After a few
            // seconds the file is gone for good, and the window keeps
            // showing what it last read.
            guard attempt < 20 else { return }
            after(.milliseconds(150)) { [weak self] in self?.watch(attempt: attempt + 1) }
            return
        }
        let source = DispatchSource.makeFileSystemObjectSource(
            fileDescriptor: descriptor, eventMask: [.write, .extend, .delete, .rename], queue: .main)
        source.setEventHandler { [weak self] in
            MainActor.assumeIsolated {
                guard let self, let source = self.source else { return }
                let replaced = !source.data.intersection([.delete, .rename]).isEmpty
                if replaced {
                    source.cancel()
                    self.source = nil
                    self.watch(attempt: 0)
                }
                self.changed()
            }
        }
        source.setCancelHandler { close(descriptor) }
        self.source = source
        source.resume()
        // Re-opened after a replacement: whatever was written before the new
        // watch began would otherwise be missed.
        if attempt > 0 { changed() }
    }

    /// A save is several events; one reload follows the last of them.
    private func changed() {
        pending?.cancel()
        let work = DispatchWorkItem { [weak self] in
            MainActor.assumeIsolated {
                guard let self, !self.stopped else { return }
                self.onChange()
            }
        }
        pending = work
        DispatchQueue.main.asyncAfter(deadline: .now() + .milliseconds(120), execute: work)
    }

    private func after(_ delay: DispatchTimeInterval, _ body: @escaping @MainActor () -> Void) {
        DispatchQueue.main.asyncAfter(deadline: .now() + delay) {
            MainActor.assumeIsolated { body() }
        }
    }
}

import AppKit
import EmdiCore
import WebKit

/// A document's window: the rendered page, and nothing else until ⌘F asks
/// for the find bar.
@MainActor
final class ViewerWindowController: NSWindowController, NSWindowDelegate {
    private let page: MarkdownPage
    private let findBar = FindBar()
    private var findBarShown: NSLayoutConstraint!
    private var findBarHidden: NSLayoutConstraint!
    private var watcher: FileWatcher?
    private var observers: [any NSObjectProtocol] = []
    private var appearanceObservation: NSKeyValueObservation?

    // Its own reference: AppKit sets `document` only once the controller has
    // been added to the document, which is after `init` has needed it.
    private unowned let markdown: MarkdownDocument

    init(document: MarkdownDocument) {
        markdown = document
        let store = SettingsStore.shared
        page = MarkdownPage(
            fileURL: document.fileURL ?? URL(fileURLWithPath: "/"), text: document.text,
            settings: store.settings, systemIsDark: SettingsStore.systemIsDark)

        let window = NSWindow(
            contentRect: NSRect(x: 0, y: 0, width: 860, height: 900),
            styleMask: [.titled, .closable, .miniaturizable, .resizable], backing: .buffered, defer: true)
        window.minSize = NSSize(width: 360, height: 240)
        window.titlebarAppearsTransparent = true
        window.isReleasedWhenClosed = false
        window.tabbingIdentifier = "EmdiDocument"
        super.init(window: window)
        window.delegate = self

        let content = NSView()
        let webView = page.webView
        webView.translatesAutoresizingMaskIntoConstraints = false
        findBar.translatesAutoresizingMaskIntoConstraints = false
        content.addSubview(webView)
        content.addSubview(findBar)
        findBarShown = findBar.topAnchor.constraint(equalTo: content.topAnchor)
        findBarHidden = findBar.bottomAnchor.constraint(equalTo: content.topAnchor)
        NSLayoutConstraint.activate([
            findBarHidden,
            findBar.leadingAnchor.constraint(equalTo: content.leadingAnchor),
            findBar.trailingAnchor.constraint(equalTo: content.trailingAnchor),
            webView.topAnchor.constraint(equalTo: findBar.bottomAnchor),
            webView.leadingAnchor.constraint(equalTo: content.leadingAnchor),
            webView.trailingAnchor.constraint(equalTo: content.trailingAnchor),
            webView.bottomAnchor.constraint(equalTo: content.bottomAnchor),
        ])
        findBar.isHidden = true
        window.contentView = content
        window.setContentSize(NSSize(width: 860, height: 900))
        window.center()
        // New windows open where and as large as the last one was left.
        window.setFrameAutosaveName("EmdiDocumentWindow")
        shouldCascadeWindows = true

        findBar.onFind = { [weak self] text, backwards in self?.find(text, backwards: backwards) }
        findBar.onClose = { [weak self] in self?.hideFindBar() }
        page.onLink = { [weak self] action in self?.follow(action) }

        observers.append(NotificationCenter.default.addObserver(
            forName: SettingsStore.didChange, object: nil, queue: .main
        ) { [weak self] _ in
            MainActor.assumeIsolated { self?.settingsChanged() }
        })
        // Light to dark and back, when the theme follows the system.
        appearanceObservation = NSApp.observe(\.effectiveAppearance) { [weak self] _, _ in
            MainActor.assumeIsolated { self?.settingsChanged() }
        }
        applyChrome()
        watch()
    }

    @available(*, unavailable)
    required init?(coder: NSCoder) { fatalError() }

    // MARK: The document

    func documentChanged() {
        guard let url = markdown.fileURL else { return }
        page.show(text: markdown.text, fileURL: url)
    }

    func documentMoved() {
        watch()
        documentChanged()
        // Whatever was written between the old watch ending and the new one
        // beginning.
        markdown.reloadFromDisk()
    }

    private func watch() {
        watcher?.stop()
        watcher = nil
        guard let url = markdown.fileURL else { return }
        watcher = FileWatcher(url: url) { [weak self] in self?.markdown.reloadFromDisk() }
    }

    func windowWillClose(_ notification: Notification) {
        watcher?.stop()
        watcher = nil
        observers.forEach(NotificationCenter.default.removeObserver)
        observers = []
        appearanceObservation = nil
    }

    // MARK: Settings

    private func settingsChanged() {
        page.apply(settings: SettingsStore.shared.settings, systemIsDark: SettingsStore.systemIsDark)
        applyChrome()
    }

    /// The title bar takes the theme's background, so the window is one
    /// surface, and its text and buttons the matching light or dark look.
    private func applyChrome() {
        guard let window else { return }
        let theme = page.theme
        window.backgroundColor = NSColor(cssHex: theme.background)
        window.appearance = SettingsStore.shared.settings.followsSystem
            ? nil : NSAppearance(named: theme.isDark ? .darkAqua : .aqua)
    }

    // MARK: Links

    private func follow(_ action: LinkAction) {
        switch action {
        case .openDocument(let url):
            NSDocumentController.shared.openDocument(withContentsOf: url, display: true) { _, _, error in
                if let error { NSApp.presentError(error) }
            }
        case .openExternally(let url):
            NSWorkspace.shared.open(url)
        case .reveal(let url):
            if FileManager.default.fileExists(atPath: url.path) {
                NSWorkspace.shared.activateFileViewerSelecting([url])
            } else {
                NSSound.beep()
            }
        case .stay, .ignore:
            break
        }
    }

    // MARK: Find

    @objc func showFindBar(_ sender: Any?) {
        if findBar.isHidden {
            findBar.isHidden = false
            findBarHidden.isActive = false
            findBarShown.isActive = true
        }
        findBar.focus()
    }

    private func hideFindBar() {
        guard !findBar.isHidden else { return }
        findBarShown.isActive = false
        findBarHidden.isActive = true
        findBar.isHidden = true
        window?.makeFirstResponder(page.webView)
    }

    @objc func findNext(_ sender: Any?) {
        findBar.isHidden ? showFindBar(sender) : find(findBar.searchText, backwards: false)
    }

    @objc func findPrevious(_ sender: Any?) {
        findBar.isHidden ? showFindBar(sender) : find(findBar.searchText, backwards: true)
    }

    private func find(_ text: String, backwards: Bool) {
        guard !text.isEmpty else { return }
        let configuration = WKFindConfiguration()
        configuration.backwards = backwards
        configuration.wraps = true
        configuration.caseSensitive = false
        page.webView.find(text, configuration: configuration) { result in
            if !result.matchFound { NSSound.beep() }
        }
    }

    // MARK: File menu

    @objc func reloadDocument(_ sender: Any?) {
        markdown.reloadFromDisk()
    }

    @objc func revealInFinder(_ sender: Any?) {
        guard let url = markdown.fileURL else { return }
        NSWorkspace.shared.activateFileViewerSelecting([url])
    }

    @objc func copyPath(_ sender: Any?) {
        guard let url = markdown.fileURL else { return }
        NSPasteboard.general.clearContents()
        NSPasteboard.general.setString(url.path, forType: .string)
    }

    /// Hands the file to whatever edits markdown on this Mac: the app the
    /// user picked in Settings, else the system's text editor.
    @objc func openInEditor(_ sender: Any?) {
        guard let url = markdown.fileURL else { return }
        let editor = ExternalEditor.current
        NSWorkspace.shared.open([url], withApplicationAt: editor, configuration: NSWorkspace.OpenConfiguration()) { _, error in
            guard let error else { return }
            Task { @MainActor in NSApp.presentError(error) }
        }
    }

    @objc func printDocument(_ sender: Any?) {
        guard let window else { return }
        let info = NSPrintInfo.shared.copy() as! NSPrintInfo
        info.horizontalPagination = .fit
        info.verticalPagination = .automatic
        info.isVerticallyCentered = false
        info.topMargin = 36
        info.bottomMargin = 36
        info.leftMargin = 36
        info.rightMargin = 36
        let operation = page.webView.printOperation(with: info)
        // WebKit's print view has no size until it is given one.
        operation.view?.frame = NSRect(origin: .zero, size: info.paperSize)
        operation.runModal(for: window, delegate: nil, didRun: nil, contextInfo: nil)
    }
}

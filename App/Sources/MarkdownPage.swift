import AppKit
import EmdiCore
import WebKit

/// One document's web view. It loads the page shell from the app itself,
/// hands the markdown to the page's script, and answers every request the
/// page makes: nothing is read from disk or the network except what
/// `PageResource` allows.
@MainActor
final class MarkdownPage: NSObject, WKNavigationDelegate {
    let webView: WKWebView

    /// What a clicked link asks for, other than a place in the page.
    var onLink: (LinkAction) -> Void = { _ in }

    private(set) var fileURL: URL
    private var text: String
    private var settings: ViewerSettings
    private var systemIsDark: Bool
    private var shellLoaded = false

    /// How many times the page has finished drawing, and what the last one
    /// reported. Tests wait on these.
    private(set) var renderCount = 0
    private(set) var lastRender: [String: Any] = [:]
    private(set) var lastError: String?

    init(fileURL: URL, text: String, settings: ViewerSettings, systemIsDark: Bool) {
        self.fileURL = fileURL.standardizedFileURL
        self.text = text
        self.settings = settings
        self.systemIsDark = systemIsDark

        let configuration = WKWebViewConfiguration()
        // Nothing a page stores outlives the window.
        configuration.websiteDataStore = .nonPersistent()
        configuration.preferences.javaScriptCanOpenWindowsAutomatically = false
        configuration.suppressesIncrementalRendering = true
        webView = WKWebView(frame: NSRect(x: 0, y: 0, width: 860, height: 900), configuration: Self.registering(configuration))
        super.init()
        handlerBox(for: configuration).page = self
        webView.navigationDelegate = self
        webView.allowsBackForwardNavigationGestures = false
        webView.allowsMagnification = true
        #if DEBUG
        webView.isInspectable = true
        #endif
        applyBackground()
        loadShell()
    }

    // MARK: Content

    func show(text: String, fileURL: URL) {
        let fileURL = fileURL.standardizedFileURL
        self.text = text
        if fileURL != self.fileURL {
            // Moved or renamed: relative images now resolve somewhere else.
            self.fileURL = fileURL
            loadShell()
        } else {
            render()
        }
    }

    func apply(settings: ViewerSettings, systemIsDark: Bool) {
        let policyChanged = settings.remoteImages != self.settings.remoteImages
        self.settings = settings
        self.systemIsDark = systemIsDark
        applyBackground()
        if policyChanged {
            // The policy is part of the shell, so the shell is loaded again.
            loadShell()
        } else if shellLoaded {
            call("await emdi.applySettings(options)", ["options": options]) { _ in }
        }
    }

    var theme: Theme { settings.theme(systemIsDark: systemIsDark) }

    private var options: [String: Any] { settings.pageOptions(systemIsDark: systemIsDark) }
    private var pageURL: URL { PageAddress.pageURL(for: fileURL) }

    private func applyBackground() {
        // Before the page draws, and beyond its ends when scrolling bounces.
        webView.underPageBackgroundColor = NSColor(cssHex: theme.background)
    }

    private func loadShell() {
        shellLoaded = false
        webView.load(URLRequest(url: pageURL))
    }

    private func render() {
        guard shellLoaded else { return }
        call("return await emdi.render(text, options)", ["text": text, "options": options]) { [weak self] value in
            guard let self else { return }
            self.lastRender = value as? [String: Any] ?? [:]
            self.renderCount += 1
        }
    }

    private func call(_ body: String, _ arguments: [String: Any], then: @escaping @MainActor (Any?) -> Void) {
        webView.callAsyncJavaScript(body, arguments: arguments, in: nil, in: .page) { [weak self] result in
            MainActor.assumeIsolated {
                switch result {
                case .success(let value):
                    self?.lastError = nil
                    then(value)
                case .failure(let error):
                    self?.lastError = "\(error)"
                    NSLog("Emdi: the page's script failed: %@", "\(error)")
                }
            }
        }
    }

    // MARK: WKNavigationDelegate

    func webView(_ webView: WKWebView, didFinish navigation: WKNavigation!) {
        shellLoaded = true
        render()
    }

    func webView(_ webView: WKWebView, decidePolicyFor navigationAction: WKNavigationAction) async -> WKNavigationActionPolicy {
        guard let url = navigationAction.request.url else { return .cancel }
        let action = LinkAction.action(for: url, page: pageURL)
        if action == .stay, navigationAction.targetFrame?.isMainFrame == true { return .allow }
        // Only a click acts on a link; nothing else may send the user anywhere.
        if navigationAction.navigationType == .linkActivated, action != .stay { onLink(action) }
        return .cancel
    }

    func webViewWebContentProcessDidTerminate(_ webView: WKWebView) {
        loadShell()
    }

    // MARK: Requests from the page

    /// Answered in full before returning, so there is never a task left to
    /// stop.
    fileprivate func answer(_ task: any WKURLSchemeTask) {
        guard let url = task.request.url else { return task.didFailWithError(URLError(.badURL)) }

        var headers = ["Cache-Control": "no-store", "X-Content-Type-Options": "nosniff"]
        let body: Data?
        let mimeType: String
        switch PageResource.resolve(url, document: fileURL) {
        case .shell:
            body = Data(PageShell.html(remoteImages: settings.remoteImages).utf8)
            mimeType = "text/html; charset=utf-8"
            headers["Content-Security-Policy"] = PageShell.contentSecurityPolicy(remoteImages: settings.remoteImages)
        case .bundled(let folder, let path, let type):
            body = Bundle.main.resourceURL.flatMap { try? Data(contentsOf: $0.appendingPathComponent(folder).appendingPathComponent(path)) }
            mimeType = "\(type); charset=utf-8"
        case .image(let file, let type):
            body = try? Data(contentsOf: file, options: .mappedIfSafe)
            mimeType = type
        case .denied:
            body = nil
            mimeType = "text/plain"
        }

        headers["Content-Type"] = mimeType
        guard let body else {
            let response = HTTPURLResponse(url: url, statusCode: 404, httpVersion: "HTTP/1.1", headerFields: headers)!
            task.didReceive(response)
            task.didFinish()
            return
        }
        headers["Content-Length"] = "\(body.count)"
        task.didReceive(HTTPURLResponse(url: url, statusCode: 200, httpVersion: "HTTP/1.1", headerFields: headers)!)
        task.didReceive(body)
        task.didFinish()
    }

    // MARK: The handler's registration

    // WKWebView keeps its scheme handler alive, and the handler must exist
    // before the web view does, which is before `self` can be used. A box
    // registered first, pointing weakly back at the page, solves both.
    private final class HandlerBox: NSObject, WKURLSchemeHandler {
        weak var page: MarkdownPage?

        func webView(_ webView: WKWebView, start task: any WKURLSchemeTask) {
            guard let page else { return task.didFailWithError(URLError(.cancelled)) }
            page.answer(task)
        }

        func webView(_ webView: WKWebView, stop task: any WKURLSchemeTask) {}
    }

    private static func registering(_ configuration: WKWebViewConfiguration) -> WKWebViewConfiguration {
        configuration.setURLSchemeHandler(HandlerBox(), forURLScheme: PageAddress.scheme)
        return configuration
    }

    private func handlerBox(for configuration: WKWebViewConfiguration) -> HandlerBox {
        configuration.urlSchemeHandler(forURLScheme: PageAddress.scheme) as! HandlerBox
    }
}

extension NSColor {
    /// `#rrggbb`, as the themes write their colours.
    convenience init(cssHex: String) {
        let value = UInt32(cssHex.dropFirst(), radix: 16) ?? 0
        self.init(srgbRed: CGFloat((value >> 16) & 0xFF) / 255, green: CGFloat((value >> 8) & 0xFF) / 255,
                  blue: CGFloat(value & 0xFF) / 255, alpha: 1)
    }
}

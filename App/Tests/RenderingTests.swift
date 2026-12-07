import AppKit
import EmdiCore
import Testing
import WebKit
@testable import Emdi

/// The page, drawn by a real web view from the app's own bundle. These are
/// the promises a reader relies on: code is highlighted, diagrams are drawn,
/// images beside the file show, and nothing a document says is run.
@MainActor
@Suite(.serialized)
struct RenderingTests {
    final class Marker {}

    static var fixtures: URL {
        Bundle(for: Marker.self).resourceURL!.appendingPathComponent("Fixtures")
    }

    /// A page showing the fixture, in a window that is never put on screen.
    @MainActor struct Shown {
        let page: MarkdownPage
        let window: NSWindow

        func js<T>(_ body: String, as type: T.Type = T.self) async throws -> T? {
            try await page.webView.callAsyncJavaScript(body, arguments: [:], in: nil, contentWorld: .page) as? T
        }

        func count(_ selector: String) async throws -> Int {
            try await js("return document.querySelectorAll(\(Self.literal(selector))).length", as: Int.self) ?? -1
        }

        static func literal(_ text: String) -> String {
            String(data: try! JSONEncoder().encode(text), encoding: .utf8)!
        }
    }

    func show(_ name: String = "sample.md", settings: ViewerSettings = ViewerSettings(), text: String? = nil) async throws -> Shown {
        let url = Self.fixtures.appendingPathComponent(name)
        let text = try text ?? String(contentsOf: url, encoding: .utf8)
        let page = MarkdownPage(fileURL: url, text: text, settings: settings, systemIsDark: false)
        let window = NSWindow(contentRect: NSRect(x: 0, y: 0, width: 800, height: 600), styleMask: [.titled], backing: .buffered, defer: false)
        window.contentView = page.webView
        let shown = Shown(page: page, window: window)
        try await rendered(shown, times: 1)
        return shown
    }

    func rendered(_ shown: Shown, times: Int) async throws {
        let done = try await eventually(within: .seconds(30)) { shown.page.renderCount >= times || shown.page.lastError != nil }
        #expect(shown.page.lastError == nil, "\(shown.page.lastError ?? "")")
        try #require(done, "the page never finished drawing")
    }

    @Test func codeIsHighlighted() async throws {
        let shown = try await show()
        #expect(try await shown.count("pre > code.language-swift .hljs-keyword") > 0)
        #expect(try await shown.count("pre > code.language-swift .hljs-string") > 0)
        #expect(try await shown.js("return document.getElementById('code-style').getAttribute('href')", as: String.self)
            == "emdi://app/WebLibs/hljs/github.min.css")
        // The stylesheet really loaded: a keyword has the theme's colour.
        let colour = try await shown.js(
            "return getComputedStyle(document.querySelector('.hljs-keyword')).color", as: String.self)
        #expect(colour == "rgb(215, 58, 73)")
    }

    @Test func mermaidDiagramsAreDrawn() async throws {
        let shown = try await show()
        #expect(shown.page.lastRender["diagrams"] as? Int == 1)
        #expect(try await shown.count(".mermaid-diagram > svg") == 1)
        #expect(try await shown.count(".mermaid-diagram > svg .node") == 4)
        // The one that is not a diagram says so and shows its source.
        #expect(try await shown.count(".mermaid-diagram.mermaid-error > pre") == 1)
        // mermaid leaves nothing of its own outside the content.
        #expect(try await shown.count("body > :not(main)") == 0)
    }

    @Test func imagesBesideTheFileShow() async throws {
        let shown = try await show()
        let width = try await shown.js(
            """
            const image = document.querySelector('img[alt="a blue square"]');
            await image.decode().catch(() => {});
            return image.naturalWidth;
            """, as: Int.self)
        #expect(width == 8)
    }

    @Test func remoteImagesAreNotRequestedUnlessAsked() async throws {
        let shown = try await show()
        #expect(try await shown.count("img[src^='https:']") == 0)
        #expect(try await shown.js("return document.querySelector('.remote-image').textContent", as: String.self) == "a remote badge")

        var settings = ViewerSettings()
        settings.remoteImages = true
        shown.page.apply(settings: settings, systemIsDark: false)
        try await rendered(shown, times: 2)
        #expect(try await shown.count("img[src='https://example.com/badge.svg']") == 1)
        let policy = try await shown.js(
            "return document.querySelector('meta[http-equiv=Content-Security-Policy]').content", as: String.self)
        #expect(policy?.contains("https:") == true)
    }

    @Test func whatADocumentSaysIsNotRun() async throws {
        let shown = try await show()
        // Give a handler that was going to fire the time to.
        try await Task.sleep(for: .milliseconds(300))
        #expect(try await shown.js("return window.pwned === undefined", as: Bool.self) == true)
        #expect(try await shown.count("#content script") == 0)
        #expect(try await shown.count("#content :not(svg) > style") == 0)
        #expect(try await shown.count("#content [onerror]") == 0)
        #expect(try await shown.count("#content input:not([type=checkbox])") == 0)
        #expect(try await shown.count("#content a[href^='javascript:']") == 0)
        // Harmless HTML stays.
        #expect(try await shown.count("#content details:not(.front-matter) > summary") == 1)
        #expect(try await shown.count("#content h1") == 1)
        #expect(try await shown.js("return getComputedStyle(document.querySelector('h1')).display", as: String.self) == "block")
    }

    /// Behind the sanitizer stands the policy: even a script the page itself
    /// adds inline does not run.
    @Test func thePolicyRefusesInlineScript() async throws {
        let shown = try await show()
        let ran = try await shown.js(
            """
            const script = document.createElement('script');
            script.textContent = 'window.inlineRan = true';
            document.head.append(script);
            return window.inlineRan === true;
            """, as: Bool.self)
        #expect(ran == false)
    }

    /// Nothing but images comes from beside the document, whatever asks.
    @Test func onlyImagesAreServedFromDisk() async throws {
        let shown = try await show()
        let loaded = try await shown.js(
            """
            return await new Promise((resolve) => {
              const image = new Image();
              image.onload = () => resolve(true);
              image.onerror = () => resolve(false);
              image.src = 'other.md';
            });
            """, as: Bool.self)
        #expect(loaded == false)
    }

    @Test func gitHubFlavouredPartsAreDrawn() async throws {
        let shown = try await show()
        #expect(try await shown.count("h1#a-heading") == 1)
        #expect(try await shown.count("h2#second-part") == 1)
        #expect(try await shown.count("input[type=checkbox][disabled]") == 2)
        #expect(try await shown.count("input[type=checkbox][checked]") == 1)
        #expect(try await shown.count("blockquote.alert.alert-warning > .alert-title") == 1)
        #expect(try await shown.count(".table-scroll > table td") == 2)
        #expect(try await shown.count(".footnotes li") == 1)
        #expect(try await shown.count("details.front-matter pre") == 1)
        // The front matter is not also drawn as a rule and a heading.
        #expect(try await shown.count("#content > hr:not(.footnotes-sep)") == 0)
    }

    @Test func aThemeChangeRestylesThePageAndItsDiagrams() async throws {
        let shown = try await show()
        var settings = ViewerSettings()
        settings.themeID = "dracula"
        settings.codeFont = "Menlo"
        settings.fontSize = 20
        shown.page.apply(settings: settings, systemIsDark: false)

        let dracula = try #require(Theme.named("dracula"))
        let restyled = try await eventually {
            shown.page.webView.underPageBackgroundColor == NSColor(cssHex: dracula.background)
        }
        #expect(restyled)
        // The diagrams are redrawn a moment after the colours change.
        let fill = try await shown.js(
            """
            for (let i = 0; i < 40; i++) {
              const shape = document.querySelector('.mermaid-diagram > svg .node rect, .mermaid-diagram > svg .node polygon');
              if (shape && getComputedStyle(shape).fill === 'rgb(33, 34, 44)') return true;
              await new Promise((resolve) => setTimeout(resolve, 50));
            }
            return false;
            """, as: Bool.self)
        #expect(fill == true, "the diagram was not redrawn in the new theme")
        #expect(try await shown.js("return getComputedStyle(document.documentElement).backgroundColor", as: String.self) == "rgb(40, 42, 54)")
        #expect(try await shown.js("return document.getElementById('code-style').getAttribute('href')", as: String.self)
            == "emdi://app/WebLibs/hljs/dracula.min.css")
        #expect(try await shown.js("return getComputedStyle(document.querySelector('pre > code')).fontFamily", as: String.self)?.hasPrefix("Menlo") == true)
        #expect(try await shown.js("return getComputedStyle(document.documentElement).fontSize", as: String.self) == "20px")
    }

    @Test func changedTextIsDrawnAgain() async throws {
        let shown = try await show()
        shown.page.show(text: "# Rewritten\n\nNew words.", fileURL: Self.fixtures.appendingPathComponent("sample.md"))
        try await rendered(shown, times: 2)
        #expect(try await shown.js("return document.querySelector('h1').textContent", as: String.self) == "Rewritten")
        #expect(try await shown.count(".mermaid-diagram") == 0)
    }

    @Test func linksLeaveThePageOnlyThroughTheApp() async throws {
        let shown = try await show()
        var followed: [LinkAction] = []
        shown.page.onLink = { followed.append($0) }
        let pageURL = shown.page.webView.url

        // WebKit treats a synthetic click as a link activation.
        _ = try await shown.js("document.querySelector('a[href=\"other.md\"]').click(); return true", as: Bool.self)
        _ = try await shown.js("document.querySelector('a[href=\"https://example.com\"]').click(); return true", as: Bool.self)
        let got = try await eventually { followed.count == 2 }
        #expect(got)
        #expect(followed.first == .openDocument(Self.fixtures.appendingPathComponent("other.md").standardizedFileURL))
        #expect(followed.last == .openExternally(URL(string: "https://example.com/")!))
        // And the page itself went nowhere.
        #expect(shown.page.webView.url == pageURL)
        #expect(try await shown.count("h1#a-heading") == 1)
    }
}

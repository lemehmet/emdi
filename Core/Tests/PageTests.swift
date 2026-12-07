import Foundation
import Testing
@testable import EmdiCore

struct PageAddressTests {
    let document = URL(fileURLWithPath: "/Users/someone/My Notes/read me.md")

    @Test func aFilesAddressRoundTrips() {
        let page = PageAddress.pageURL(for: document)
        #expect(page.absoluteString == "emdi://doc/Users/someone/My%20Notes/read%20me.md")
        #expect(PageAddress.fileURL(for: page) == document)
    }

    @Test func unusualNamesRoundTrip() {
        for name in ["a#b.md", "what?.md", "100%.md", "naïve.md", "日本語.md", "a+b&c=d.md"] {
            let file = URL(fileURLWithPath: "/tmp/\(name)")
            #expect(PageAddress.fileURL(for: PageAddress.pageURL(for: file)) == file, "\(name)")
        }
    }

    @Test func relativeLinksResolveToTheFilesTheyMean() throws {
        let page = PageAddress.pageURL(for: document)
        let image = try #require(URL(string: "img/shot.png", relativeTo: page))
        #expect(PageAddress.fileURL(for: image)?.path == "/Users/someone/My Notes/img/shot.png")
        let parent = try #require(URL(string: "../other.md#part", relativeTo: page))
        #expect(PageAddress.fileURL(for: parent)?.path == "/Users/someone/other.md")
    }

    @Test func theDocumentItselfIsTheShell() {
        let page = PageAddress.pageURL(for: document)
        #expect(PageResource.resolve(page, document: document) == .shell)
        #expect(PageResource.resolve(URL(string: page.absoluteString + "#part")!, document: document) == .shell)
    }

    @Test func imagesBesideTheDocumentAreServed() {
        let url = URL(string: "emdi://doc/Users/someone/My%20Notes/img/shot.PNG?v=2")!
        #expect(PageResource.resolve(url, document: document)
            == .image(URL(fileURLWithPath: "/Users/someone/My Notes/img/shot.PNG"), mimeType: "image/png"))
        let svg = URL(string: "emdi://doc/Users/someone/logo.svg")!
        #expect(PageResource.resolve(svg, document: document) == .image(URL(fileURLWithPath: "/Users/someone/logo.svg"), mimeType: "image/svg+xml"))
    }

    @Test(arguments: [
        "emdi://doc/Users/someone/.ssh/id_ed25519",
        "emdi://doc/Users/someone/My%20Notes/other.md",
        "emdi://doc/Users/someone/My%20Notes/script.js",
        "emdi://doc/etc/passwd",
        "emdi://doc/Users/someone/page.html",
    ])
    func nothingElseBesideTheDocumentIsServed(address: String) {
        #expect(PageResource.resolve(URL(string: address)!, document: document) == .denied)
    }

    @Test func thePagesOwnFilesComeFromTheBundle() {
        #expect(PageResource.resolve(URL(string: "emdi://app/Viewer/viewer.js")!, document: document)
            == .bundled(folder: "Viewer", path: "viewer.js", mimeType: "text/javascript"))
        #expect(PageResource.resolve(URL(string: "emdi://app/WebLibs/hljs/nord.min.css")!, document: document)
            == .bundled(folder: "WebLibs", path: "hljs/nord.min.css", mimeType: "text/css"))
    }

    @Test(arguments: [
        "emdi://app/Viewer/../Info.plist",
        "emdi://app/Viewer/%2e%2e/%2e%2e/Info.plist",
        "emdi://app/Contents/Info.plist",
        "emdi://app/WebLibs/licenses/mermaid.txt",
        "emdi://app/viewer.js",
        "emdi://app/Viewer/",
        "emdi://elsewhere/Viewer/viewer.js",
        "file:///etc/passwd",
        "https://example.com/viewer.js",
    ])
    func nothingElseComesFromTheBundle(address: String) {
        #expect(PageResource.resolve(URL(string: address)!, document: document) == .denied)
    }

    @Test func everyScriptTheShellNamesIsVendored() {
        for script in PageShell.scripts where script.hasPrefix("WebLibs/") {
            let file = ThemeTests.root.appendingPathComponent("Vendor/\(script)")
            #expect(FileManager.default.fileExists(atPath: file.path), "\(script)")
        }
        #expect(FileManager.default.fileExists(atPath: ThemeTests.root.appendingPathComponent("App/Viewer/viewer.js").path))
    }

    @Test func thePolicyAllowsTheWebOnlyForImagesAndOnlyWhenAsked() {
        let off = PageShell.contentSecurityPolicy(remoteImages: false)
        #expect(off.contains("default-src 'none'"))
        #expect(off.contains("script-src emdi://app;"))
        #expect(!off.contains("http"))
        #expect(!off.contains("unsafe-eval"))
        #expect(!off.contains("script-src emdi://app 'unsafe-inline'"))
        let on = PageShell.contentSecurityPolicy(remoteImages: true)
        #expect(on.contains("img-src emdi: data: https: http:;"))
        #expect(on.replacingOccurrences(of: "img-src emdi: data: https: http:;", with: "img-src emdi: data:;") == off)
        #expect(PageShell.html(remoteImages: false).contains(off))
    }
}

struct LinkPolicyTests {
    let page = PageAddress.pageURL(for: URL(fileURLWithPath: "/docs/guide/intro.md"))

    func action(_ link: String) -> LinkAction {
        LinkAction.action(for: URL(string: link, relativeTo: page)!.absoluteURL, page: page)
    }

    @Test func aPlaceInThePageStays() {
        #expect(action("#install") == .stay)
        #expect(action("intro.md#install") == .stay)
    }

    @Test func anotherMarkdownFileOpensAsADocument() {
        #expect(action("setup.md") == .openDocument(URL(fileURLWithPath: "/docs/guide/setup.md")))
        #expect(action("../README.MARKDOWN#top") == .openDocument(URL(fileURLWithPath: "/docs/README.MARKDOWN")))
        #expect(action("file:///docs/other.md") == .openDocument(URL(fileURLWithPath: "/docs/other.md")))
    }

    @Test func theWebAndMailGoToTheSystem() {
        #expect(action("https://example.com/a?b#c") == .openExternally(URL(string: "https://example.com/a?b#c")!))
        #expect(action("http://example.com") == .openExternally(URL(string: "http://example.com")!))
        #expect(action("mailto:someone@example.com") == .openExternally(URL(string: "mailto:someone@example.com")!))
    }

    /// A document cannot make a click launch something.
    @Test func otherLocalFilesAreOnlyRevealed() {
        #expect(action("install.sh") == .reveal(URL(fileURLWithPath: "/docs/guide/install.sh")))
        #expect(action("/Applications/Calculator.app") == .reveal(URL(fileURLWithPath: "/Applications/Calculator.app")))
        #expect(action("file:///Applications/Calculator.app") == .reveal(URL(fileURLWithPath: "/Applications/Calculator.app")))
    }

    @Test(arguments: ["javascript:alert(1)", "data:text/html,hi", "x-apple-reminderkit://", "ssh://host", "emdi://app/Viewer/viewer.js", "tel:123"])
    func everythingElseIsIgnored(link: String) {
        #expect(action(link) == .ignore)
    }

    @Test func markdownIsKnownByItsExtension() {
        #expect(MarkdownFile.isMarkdown(URL(fileURLWithPath: "/a/B.MD")))
        #expect(MarkdownFile.isMarkdown(URL(fileURLWithPath: "/a/b.mdown")))
        #expect(!MarkdownFile.isMarkdown(URL(fileURLWithPath: "/a/b.txt")))
        #expect(!MarkdownFile.isMarkdown(URL(fileURLWithPath: "/a/md")))
    }
}

struct TextDecodingTests {
    @Test func utf8WithAndWithoutAMark() {
        #expect(TextDecoding.text(from: Data("héllo ✓".utf8)) == "héllo ✓")
        #expect(TextDecoding.text(from: Data([0xEF, 0xBB, 0xBF]) + Data("# Title".utf8)) == "# Title")
    }

    @Test func utf16WithAMark() {
        #expect(TextDecoding.text(from: "# Títle".data(using: .utf16)!) == "# Títle")
    }

    @Test func bytesThatAreNotUTF8StillShow() {
        // "café" in Latin-1.
        #expect(TextDecoding.text(from: Data([0x63, 0x61, 0x66, 0xE9])) == "café")
    }

    @Test func emptyIsEmpty() {
        #expect(TextDecoding.text(from: Data()) == "")
    }
}

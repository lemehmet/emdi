import AppKit
import Testing
@testable import Emdi

/// The menus are built in code and most items have no target: they rely on
/// the responder chain reaching the window's controller, the document
/// controller or the application. An item nothing answers is a dead item.
@MainActor
@Suite(.serialized)
struct MenuTests {
    func items(in menu: NSMenu) -> [NSMenuItem] {
        menu.items.flatMap { item in [item] + (item.submenu.map(items(in:)) ?? []) }
    }

    @Test func everyMenuItemHasSomethingToAnswerIt() throws {
        let menu = try #require(NSApp.mainMenu)
        let scratch = try DocumentTests.Scratch("# Menus")
        let document = try MarkdownDocument(contentsOf: scratch.file, ofType: "net.daringfireball.markdown")
        document.makeWindowControllers()
        defer { document.close() }
        let controller = try #require(document.windowControllers.first)
        let window = try #require(controller.window)

        // What the chain passes through for a document window, in order,
        // plus a text field for the items that exist for the find bar.
        let chain: [NSObject] = [NSTextView(), window, controller, document, NSApp, NSApp.delegate as! NSObject, NSDocumentController.shared]
        // An item that only opens a submenu is AppKit's own business.
        let acting = items(in: menu).filter { $0.action != nil && $0.submenu == nil }
        #expect(acting.count > 25)
        for item in acting {
            let action = item.action!
            if let target = item.target as? NSObject {
                #expect(target.responds(to: action), "\(item.title) has a target that does not answer it")
            } else {
                #expect(chain.contains { $0.responds(to: action) }, "nothing answers \(item.title)")
            }
        }
    }

    @Test func theMenusAViewerNeedsAreThere() throws {
        let titles = try #require(NSApp.mainMenu).items.map(\.title)
        #expect(titles == ["Emdi", "File", "Edit", "View", "Window", "Help"])
        let file = try #require(NSApp.mainMenu?.item(withTitle: "File")?.submenu)
        // Nothing that writes.
        for title in file.items.map(\.title) {
            #expect(!title.contains("Save") && !title.contains("New") && !title.contains("Revert"))
        }
    }

    @Test func helpIsInTheBundleWithWhatItLinksTo() {
        for (name, kind) in [("README", "md"), ("SECURITY", "md"), ("THIRD_PARTY_NOTICES", "md")] {
            #expect(Bundle.main.url(forResource: name, withExtension: kind) != nil, "\(name).\(kind)")
        }
        #expect(Bundle.main.url(forResource: "LICENSE", withExtension: nil) != nil)
    }
}

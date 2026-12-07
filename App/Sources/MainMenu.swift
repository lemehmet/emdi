import AppKit

/// The menu bar, built in code: there is no nib, and a viewer's menus are
/// short. Items with no target go down the responder chain to the front
/// window's controller or the document controller.
@MainActor
enum MainMenu {
    static func build(delegate: AppDelegate, recentMenu: NSMenu, themeMenu: NSMenu) -> NSMenu {
        let main = NSMenu()
        main.addItem(submenu(app(delegate)))
        main.addItem(submenu(file(delegate, recentMenu)))
        main.addItem(submenu(edit()))
        main.addItem(submenu(view(delegate, themeMenu)))
        let window = windowMenu()
        main.addItem(submenu(window))
        NSApp.windowsMenu = window
        let help = helpMenu(delegate)
        main.addItem(submenu(help))
        NSApp.helpMenu = help
        return main
    }

    private static func submenu(_ menu: NSMenu) -> NSMenuItem {
        let item = NSMenuItem(title: menu.title, action: nil, keyEquivalent: "")
        item.submenu = menu
        return item
    }

    private static func item(
        _ title: String, _ action: Selector?, _ key: String = "", _ modifiers: NSEvent.ModifierFlags = .command, target: AnyObject? = nil
    ) -> NSMenuItem {
        let item = NSMenuItem(title: title, action: action, keyEquivalent: key)
        item.keyEquivalentModifierMask = modifiers
        item.target = target
        return item
    }

    private static func app(_ delegate: AppDelegate) -> NSMenu {
        let menu = NSMenu(title: "Emdi")
        menu.addItem(item("About Emdi", #selector(NSApplication.orderFrontStandardAboutPanel(_:))))
        menu.addItem(.separator())
        menu.addItem(item("Settings…", #selector(AppDelegate.showSettings(_:)), ",", target: delegate))
        menu.addItem(item("Make Emdi the Default Markdown Viewer", #selector(AppDelegate.makeDefaultViewer(_:)), target: delegate))
        menu.addItem(.separator())
        let services = NSMenu(title: "Services")
        menu.addItem(submenu(services))
        NSApp.servicesMenu = services
        menu.addItem(.separator())
        menu.addItem(item("Hide Emdi", #selector(NSApplication.hide(_:)), "h"))
        menu.addItem(item("Hide Others", #selector(NSApplication.hideOtherApplications(_:)), "h", [.command, .option]))
        menu.addItem(item("Show All", #selector(NSApplication.unhideAllApplications(_:))))
        menu.addItem(.separator())
        menu.addItem(item("Quit Emdi", #selector(NSApplication.terminate(_:)), "q"))
        return menu
    }

    private static func file(_ delegate: AppDelegate, _ recentMenu: NSMenu) -> NSMenu {
        let menu = NSMenu(title: "File")
        menu.addItem(item("Open…", #selector(NSDocumentController.openDocument(_:)), "o"))
        menu.addItem(submenu(recentMenu))
        menu.addItem(.separator())
        menu.addItem(item("Close", #selector(NSWindow.performClose(_:)), "w"))
        menu.addItem(.separator())
        menu.addItem(item("Reload", #selector(ViewerWindowController.reloadDocument(_:)), "r"))
        menu.addItem(item("Open in Editor", #selector(ViewerWindowController.openInEditor(_:)), "e"))
        menu.addItem(item("Choose Editor…", #selector(AppDelegate.chooseEditor(_:)), target: delegate))
        menu.addItem(.separator())
        menu.addItem(item("Show in Finder", #selector(ViewerWindowController.revealInFinder(_:)), "r", [.command, .shift]))
        menu.addItem(item("Copy Path", #selector(ViewerWindowController.copyPath(_:)), "c", [.command, .option]))
        menu.addItem(.separator())
        menu.addItem(item("Print…", #selector(ViewerWindowController.printDocument(_:)), "p"))
        return menu
    }

    private static func edit() -> NSMenu {
        let menu = NSMenu(title: "Edit")
        menu.addItem(item("Copy", #selector(NSText.copy(_:)), "c"))
        menu.addItem(item("Select All", #selector(NSText.selectAll(_:)), "a"))
        menu.addItem(.separator())
        // The find bar's own field needs these to be a text field at all.
        menu.addItem(item("Cut", #selector(NSText.cut(_:)), "x"))
        menu.addItem(item("Paste", #selector(NSText.paste(_:)), "v"))
        menu.addItem(.separator())
        menu.addItem(item("Find…", #selector(ViewerWindowController.showFindBar(_:)), "f"))
        menu.addItem(item("Find Next", #selector(ViewerWindowController.findNext(_:)), "g"))
        menu.addItem(item("Find Previous", #selector(ViewerWindowController.findPrevious(_:)), "g", [.command, .shift]))
        return menu
    }

    private static func view(_ delegate: AppDelegate, _ themeMenu: NSMenu) -> NSMenu {
        let menu = NSMenu(title: "View")
        menu.addItem(submenu(themeMenu))
        menu.addItem(.separator())
        menu.addItem(item("Actual Size", #selector(AppDelegate.actualSize(_:)), "0", target: delegate))
        menu.addItem(item("Zoom In", #selector(AppDelegate.zoomIn(_:)), "+", target: delegate))
        menu.addItem(item("Zoom Out", #selector(AppDelegate.zoomOut(_:)), "-", target: delegate))
        menu.addItem(.separator())
        menu.addItem(item("Load Remote Images", #selector(AppDelegate.toggleRemoteImages(_:)), target: delegate))
        // AppKit adds Enter Full Screen to a menu named View itself.
        return menu
    }

    private static func windowMenu() -> NSMenu {
        let menu = NSMenu(title: "Window")
        menu.addItem(item("Minimize", #selector(NSWindow.performMiniaturize(_:)), "m"))
        menu.addItem(item("Zoom", #selector(NSWindow.performZoom(_:))))
        menu.addItem(.separator())
        menu.addItem(item("Bring All to Front", #selector(NSApplication.arrangeInFront(_:))))
        return menu
    }

    private static func helpMenu(_ delegate: AppDelegate) -> NSMenu {
        let menu = NSMenu(title: "Help")
        menu.addItem(item("Emdi Help", #selector(AppDelegate.showHelp(_:)), "?", target: delegate))
        return menu
    }
}

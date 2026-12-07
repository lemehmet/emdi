import AppKit
import EmdiCore
import SwiftUI

@MainActor
final class AppDelegate: NSObject, NSApplicationDelegate, NSMenuItemValidation, NSMenuDelegate {
    private var settingsWindow: NSWindowController?
    private let recentMenu = NSMenu(title: "Open Recent")
    private let themeMenu = NSMenu(title: "Theme")

    /// Hosted tests launch the app; it must not put a panel on screen.
    private var isUnderTest: Bool { ProcessInfo.processInfo.environment["XCTestConfigurationFilePath"] != nil }

    func applicationWillFinishLaunching(_ notification: Notification) {
        NSApp.mainMenu = MainMenu.build(delegate: self, recentMenu: recentMenu, themeMenu: themeMenu)
        recentMenu.delegate = self
        themeMenu.delegate = self
    }

    // There is no such thing as an untitled document here. Launched with no
    // file, or clicked in the Dock with no window, the app asks for one.
    func applicationShouldOpenUntitledFile(_ sender: NSApplication) -> Bool { true }

    func applicationOpenUntitledFile(_ sender: NSApplication) -> Bool {
        if !isUnderTest { NSDocumentController.shared.openDocument(nil) }
        return true
    }

    // A viewer with nothing to show has no reason to stay in the Dock.
    func applicationShouldTerminateAfterLastWindowClosed(_ sender: NSApplication) -> Bool { !isUnderTest }

    func applicationSupportsSecureRestorableState(_ app: NSApplication) -> Bool { true }

    // MARK: Emdi menu

    @objc func showSettings(_ sender: Any?) {
        if settingsWindow == nil {
            let hosting = NSHostingController(rootView: SettingsView(store: .shared))
            let window = NSWindow(contentViewController: hosting)
            window.title = "Emdi Settings"
            window.styleMask = [.titled, .closable]
            window.isReleasedWhenClosed = false
            window.center()
            settingsWindow = NSWindowController(window: window)
        }
        settingsWindow?.showWindow(sender)
        settingsWindow?.window?.makeKeyAndOrderFront(sender)
    }

    @objc func makeDefaultViewer(_ sender: Any?) {
        DefaultViewer.makeEmdi { error in
            if let error { NSApp.presentError(error) }
        }
    }

    // MARK: View menu

    @objc func chooseTheme(_ sender: NSMenuItem) {
        guard let id = sender.representedObject as? String else { return }
        SettingsStore.shared.settings.themeID = id
    }

    @objc func zoomIn(_ sender: Any?) { SettingsStore.shared.settings.zoomIn() }
    @objc func zoomOut(_ sender: Any?) { SettingsStore.shared.settings.zoomOut() }
    @objc func actualSize(_ sender: Any?) { SettingsStore.shared.settings.fontSize = ViewerSettings.defaultFontSize }

    @objc func toggleRemoteImages(_ sender: Any?) { SettingsStore.shared.settings.remoteImages.toggle() }

    // MARK: File menu

    @objc func openRecent(_ sender: NSMenuItem) {
        guard let url = sender.representedObject as? URL else { return }
        NSDocumentController.shared.openDocument(withContentsOf: url, display: true) { _, _, error in
            if let error { NSApp.presentError(error) }
        }
    }

    @objc func chooseEditor(_ sender: Any?) { ExternalEditor.choose() }

    // MARK: Help menu

    /// Help is the README, shown the way the app shows anything.
    @objc func showHelp(_ sender: Any?) {
        guard let url = Bundle.main.url(forResource: "README", withExtension: "md") else { return }
        NSDocumentController.shared.openDocument(withContentsOf: url, display: true) { _, _, error in
            if let error { NSApp.presentError(error) }
        }
    }

    // MARK: Menu state

    func validateMenuItem(_ item: NSMenuItem) -> Bool {
        let settings = SettingsStore.shared.settings
        switch item.action {
        case #selector(zoomIn(_:)): return settings.canZoomIn
        case #selector(zoomOut(_:)): return settings.canZoomOut
        case #selector(toggleRemoteImages(_:)):
            item.state = settings.remoteImages ? .on : .off
            return true
        case #selector(makeDefaultViewer(_:)):
            let isDefault = DefaultViewer.isEmdi
            item.state = isDefault ? .on : .off
            return !isDefault
        default: return true
        }
    }

    func menuNeedsUpdate(_ menu: NSMenu) {
        if menu === recentMenu { fillRecentMenu() }
        if menu === themeMenu { fillThemeMenu() }
    }

    private func fillRecentMenu() {
        recentMenu.removeAllItems()
        let urls = NSDocumentController.shared.recentDocumentURLs
        for url in urls {
            let item = NSMenuItem(title: url.lastPathComponent, action: #selector(openRecent(_:)), keyEquivalent: "")
            item.target = self
            item.representedObject = url
            item.toolTip = url.path
            let icon = NSWorkspace.shared.icon(forFile: url.path)
            icon.size = NSSize(width: 16, height: 16)
            item.image = icon
            recentMenu.addItem(item)
        }
        if !urls.isEmpty { recentMenu.addItem(.separator()) }
        let clear = NSMenuItem(title: "Clear Menu", action: #selector(NSDocumentController.clearRecentDocuments(_:)), keyEquivalent: "")
        clear.isEnabled = !urls.isEmpty
        recentMenu.addItem(clear)
    }

    private func fillThemeMenu() {
        themeMenu.removeAllItems()
        let settings = SettingsStore.shared.settings
        func add(_ title: String, _ id: String, on: Bool) {
            let item = NSMenuItem(title: title, action: #selector(chooseTheme(_:)), keyEquivalent: "")
            item.target = self
            item.representedObject = id
            item.state = on ? .on : .off
            themeMenu.addItem(item)
        }
        add("Match System", ViewerSettings.systemTheme, on: settings.followsSystem)
        themeMenu.addItem(.separator())
        for theme in Theme.light { add(theme.name, theme.id, on: settings.themeID == theme.id) }
        themeMenu.addItem(.separator())
        for theme in Theme.dark { add(theme.name, theme.id, on: settings.themeID == theme.id) }
    }
}

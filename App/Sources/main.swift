import AppKit

// AppKit's document architecture does the work a viewer needs (Open, Open
// Recent, one window per file, the title bar's file icon), so the app starts
// the plain AppKit way, with its menus built in code (MainMenu.swift).
let delegate = AppDelegate()
NSApplication.shared.delegate = delegate
NSApplication.shared.run()

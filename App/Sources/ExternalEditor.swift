import AppKit
import UniformTypeIdentifiers

/// The app that File ▸ Open in Editor hands a file to. Emdi only reads; for
/// the one time in a hundred a file needs changing, this is the way out.
@MainActor
enum ExternalEditor {
    private static let key = "editorApplication"

    /// The application the user picked, if it is still there.
    static var chosen: URL? {
        get {
            guard let path = UserDefaults.standard.string(forKey: key), FileManager.default.fileExists(atPath: path) else { return nil }
            return URL(fileURLWithPath: path)
        }
        set { UserDefaults.standard.set(newValue?.path, forKey: key) }
    }

    static var current: URL {
        chosen ?? NSWorkspace.shared.urlForApplication(withBundleIdentifier: "com.apple.TextEdit")
            ?? URL(fileURLWithPath: "/System/Applications/TextEdit.app")
    }

    static var currentName: String {
        FileManager.default.displayName(atPath: current.path).replacingOccurrences(of: ".app", with: "")
    }

    /// Asks for an application. Returns whether one was picked.
    @discardableResult
    static func choose() -> Bool {
        let panel = NSOpenPanel()
        panel.title = "Choose an Editor"
        panel.prompt = "Choose"
        panel.allowedContentTypes = [.application]
        panel.directoryURL = URL(fileURLWithPath: "/Applications")
        panel.allowsMultipleSelection = false
        guard panel.runModal() == .OK, let url = panel.url else { return false }
        chosen = url
        return true
    }
}

/// Whether Emdi is what Finder opens markdown files with, and making it so.
@MainActor
enum DefaultViewer {
    static let markdown = UTType("net.daringfireball.markdown") ?? .plainText

    static var isEmdi: Bool {
        NSWorkspace.shared.urlForApplication(toOpen: markdown)?.standardizedFileURL == Bundle.main.bundleURL.standardizedFileURL
    }

    /// macOS may ask the user to confirm; the completion says how it ended.
    static func makeEmdi(then: @escaping @MainActor (Error?) -> Void) {
        NSWorkspace.shared.setDefaultApplication(at: Bundle.main.bundleURL, toOpen: markdown) { error in
            Task { @MainActor in then(error) }
        }
    }
}

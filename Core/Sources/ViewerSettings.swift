import Foundation

/// How wide the text column may grow.
public enum ContentWidth: String, CaseIterable, Sendable {
    case narrow, medium, wide, full

    public var name: String {
        switch self {
        case .narrow: "Narrow"
        case .medium: "Medium"
        case .wide: "Wide"
        case .full: "Full Window"
        }
    }

    /// A CSS `max-width`.
    var css: String {
        switch self {
        case .narrow: "42rem"
        case .medium: "54rem"
        case .wide: "70rem"
        case .full: "none"
        }
    }
}

/// Everything the user can choose about how a document looks. One value for
/// the whole app: every open window shows the same settings.
public struct ViewerSettings: Equatable, Sendable {
    /// `themeID` when the theme follows the system's light or dark appearance.
    public static let systemTheme = "system"
    /// `bodyFont` and `codeFont` when the system's font is used.
    public static let systemFont = "system"
    /// `bodyFont` for the system's serif, rounded and monospaced designs.
    public static let serifFont = "serif"
    public static let roundedFont = "rounded"
    public static let monospacedFont = "monospaced"

    public static let fontSizes: [Double] = [10, 11, 12, 13, 14, 15, 16, 17, 18, 20, 22, 24, 28, 32]
    public static let defaultFontSize = 16.0

    /// `systemTheme`, or a theme's id to use it whatever the system shows.
    public var themeID = ViewerSettings.systemTheme
    public var lightThemeID = Theme.defaultLightID
    public var darkThemeID = Theme.defaultDarkID
    /// One of the constants above, or an installed font family's name.
    public var bodyFont = ViewerSettings.systemFont
    /// `systemFont` for the system's monospaced font, or a family's name.
    public var codeFont = ViewerSettings.systemFont
    public var fontSize = ViewerSettings.defaultFontSize
    public var width = ContentWidth.medium
    /// Off by default: showing a document makes no network request unless
    /// the user asks for its remote images.
    public var remoteImages = false

    public init() {}

    public var followsSystem: Bool { themeID == Self.systemTheme || Theme.named(themeID) == nil }

    /// The theme to draw with. An id that names no theme (a theme removed in
    /// an update) falls back to the default for that appearance.
    public func theme(systemIsDark: Bool) -> Theme {
        if let fixed = Theme.named(themeID) { return fixed }
        let fallback = Theme.named(systemIsDark ? Theme.defaultDarkID : Theme.defaultLightID)!
        guard let chosen = Theme.named(systemIsDark ? darkThemeID : lightThemeID) else { return fallback }
        return chosen
    }

    // MARK: Text size

    public var canZoomIn: Bool { fontSize < Self.fontSizes.last! }
    public var canZoomOut: Bool { fontSize > Self.fontSizes.first! }

    public mutating func zoomIn() {
        fontSize = Self.fontSizes.first { $0 > fontSize } ?? Self.fontSizes.last!
    }

    public mutating func zoomOut() {
        fontSize = Self.fontSizes.last { $0 < fontSize } ?? Self.fontSizes.first!
    }

    // MARK: CSS

    public var bodyFontCSS: String {
        switch bodyFont {
        case Self.systemFont, "": "-apple-system, BlinkMacSystemFont, \"Helvetica Neue\", sans-serif"
        case Self.serifFont: "ui-serif, \"New York\", Georgia, serif"
        case Self.roundedFont: "ui-rounded, \"SF Pro Rounded\", -apple-system, sans-serif"
        case Self.monospacedFont: Self.systemMonospacedCSS
        default: "\(Self.quoted(bodyFont)), -apple-system, sans-serif"
        }
    }

    public var codeFontCSS: String {
        switch codeFont {
        case Self.systemFont, "": Self.systemMonospacedCSS
        default: "\(Self.quoted(codeFont)), \(Self.systemMonospacedCSS)"
        }
    }

    private static let systemMonospacedCSS = "ui-monospace, \"SF Mono\", SFMono-Regular, Menlo, monospace"

    /// A family name as a CSS string. A name is whatever a font file says, so
    /// it is escaped rather than trusted.
    static func quoted(_ family: String) -> String {
        var out = "\""
        for scalar in family.unicodeScalars {
            switch scalar {
            case "\"", "\\": out += "\\\(scalar)"
            case _ where scalar.value < 0x20 || scalar.value == 0x7F: out += " "
            default: out.unicodeScalars.append(scalar)
            }
        }
        return out + "\""
    }

    /// What the page's `emdi.applySettings` takes: plain JSON values.
    public func pageOptions(systemIsDark: Bool) -> [String: any Sendable] {
        let theme = theme(systemIsDark: systemIsDark)
        return [
            "theme": [
                "id": theme.id,
                "dark": theme.isDark,
                "background": theme.background,
                "text": theme.text,
                "muted": theme.muted,
                "link": theme.link,
                "border": theme.border,
                "codeBackground": theme.codeBackground,
                "codeStyle": theme.codeStyle,
            ] as [String: any Sendable],
            "bodyFont": bodyFontCSS,
            "codeFont": codeFontCSS,
            "fontSize": fontSize,
            "maxWidth": width.css,
            "remoteImages": remoteImages,
        ]
    }

    // MARK: Storage

    enum Key {
        static let theme = "theme"
        static let lightTheme = "lightTheme"
        static let darkTheme = "darkTheme"
        static let bodyFont = "bodyFont"
        static let codeFont = "codeFont"
        static let fontSize = "fontSize"
        static let width = "contentWidth"
        static let remoteImages = "loadRemoteImages"
    }

    public init(defaults: UserDefaults) {
        if let value = defaults.string(forKey: Key.theme) { themeID = value }
        if let value = defaults.string(forKey: Key.lightTheme), Theme.named(value)?.isDark == false { lightThemeID = value }
        if let value = defaults.string(forKey: Key.darkTheme), Theme.named(value)?.isDark == true { darkThemeID = value }
        if let value = defaults.string(forKey: Key.bodyFont), !value.isEmpty { bodyFont = value }
        if let value = defaults.string(forKey: Key.codeFont), !value.isEmpty { codeFont = value }
        let size = defaults.double(forKey: Key.fontSize)
        if size > 0 { fontSize = min(max(size, Self.fontSizes.first!), Self.fontSizes.last!) }
        if let value = defaults.string(forKey: Key.width), let width = ContentWidth(rawValue: value) { self.width = width }
        remoteImages = defaults.bool(forKey: Key.remoteImages)
    }

    public func save(to defaults: UserDefaults) {
        defaults.set(themeID, forKey: Key.theme)
        defaults.set(lightThemeID, forKey: Key.lightTheme)
        defaults.set(darkThemeID, forKey: Key.darkTheme)
        defaults.set(bodyFont, forKey: Key.bodyFont)
        defaults.set(codeFont, forKey: Key.codeFont)
        defaults.set(fontSize, forKey: Key.fontSize)
        defaults.set(width.rawValue, forKey: Key.width)
        defaults.set(remoteImages, forKey: Key.remoteImages)
    }
}

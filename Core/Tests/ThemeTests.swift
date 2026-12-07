import Foundation
import Testing
@testable import EmdiCore

struct ThemeTests {
    /// The repository's root, from this file's place in it.
    static let root = URL(fileURLWithPath: #filePath).deletingLastPathComponent().deletingLastPathComponent().deletingLastPathComponent()

    @Test func everyThemeHasItsCodeStylesheet() {
        for theme in Theme.all {
            let sheet = Self.root.appendingPathComponent("Vendor/WebLibs/hljs/\(theme.codeStyle).min.css")
            #expect(FileManager.default.fileExists(atPath: sheet.path), "\(theme.id) names \(theme.codeStyle), which is not vendored")
        }
    }

    @Test func everyVendoredStylesheetIsOffered() throws {
        let sheets = try FileManager.default.contentsOfDirectory(atPath: Self.root.appendingPathComponent("Vendor/WebLibs/hljs").path)
        let offered = Set(Theme.all.map { "\($0.codeStyle).min.css" })
        #expect(Set(sheets) == offered)
    }

    @Test func idsAreUniqueAndColoursAreHex() {
        #expect(Set(Theme.all.map(\.id)).count == Theme.all.count)
        #expect(Theme.named(ViewerSettings.systemTheme) == nil)
        for theme in Theme.all {
            for colour in [theme.background, theme.text, theme.muted, theme.link, theme.border, theme.codeBackground] {
                #expect(colour.wholeMatch(of: /#[0-9a-f]{6}/) != nil, "\(theme.id): \(colour)")
            }
        }
    }

    /// A theme called dark must be dark: the window's own look follows it.
    @Test func darknessMatchesTheBackground() {
        for theme in Theme.all {
            let value = UInt32(theme.background.dropFirst(), radix: 16)!
            let luminance = 0.2126 * Double((value >> 16) & 0xFF) + 0.7152 * Double((value >> 8) & 0xFF) + 0.0722 * Double(value & 0xFF)
            #expect((luminance < 128) == theme.isDark, "\(theme.id)")
        }
    }

    @Test func theDefaultsExist() {
        #expect(Theme.named(Theme.defaultLightID)?.isDark == false)
        #expect(Theme.named(Theme.defaultDarkID)?.isDark == true)
    }
}

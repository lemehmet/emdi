import Foundation
import Testing
@testable import EmdiCore

struct ViewerSettingsTests {
    func defaults() -> UserDefaults {
        let name = "emdi.tests.\(UUID().uuidString)"
        let defaults = UserDefaults(suiteName: name)!
        defaults.removePersistentDomain(forName: name)
        return defaults
    }

    @Test func followsTheSystemByDefault() {
        let settings = ViewerSettings()
        #expect(settings.followsSystem)
        #expect(settings.theme(systemIsDark: false).id == "github")
        #expect(settings.theme(systemIsDark: true).id == "github-dark")
        #expect(!settings.remoteImages)
    }

    @Test func aChosenThemeIgnoresTheSystem() {
        var settings = ViewerSettings()
        settings.themeID = "nord"
        #expect(!settings.followsSystem)
        #expect(settings.theme(systemIsDark: false).id == "nord")
    }

    @Test func eachAppearanceHasItsOwnTheme() {
        var settings = ViewerSettings()
        settings.lightThemeID = "solarized-light"
        settings.darkThemeID = "dracula"
        #expect(settings.theme(systemIsDark: false).id == "solarized-light")
        #expect(settings.theme(systemIsDark: true).id == "dracula")
    }

    @Test func aThemeThatNoLongerExistsFallsBack() {
        var settings = ViewerSettings()
        settings.themeID = "removed-in-an-update"
        settings.darkThemeID = "also-gone"
        #expect(settings.followsSystem)
        #expect(settings.theme(systemIsDark: true).id == Theme.defaultDarkID)
    }

    @Test func survivesTheDefaults() {
        let store = defaults()
        var settings = ViewerSettings()
        settings.themeID = "monokai"
        settings.lightThemeID = "xcode"
        settings.darkThemeID = "nord"
        settings.bodyFont = "Charter"
        settings.codeFont = "Menlo"
        settings.fontSize = 18
        settings.width = .wide
        settings.remoteImages = true
        settings.save(to: store)
        #expect(ViewerSettings(defaults: store) == settings)
    }

    @Test func emptyDefaultsGiveTheDefaults() {
        #expect(ViewerSettings(defaults: defaults()) == ViewerSettings())
    }

    @Test func nonsenseInTheDefaultsIsIgnored() {
        let store = defaults()
        store.set("dracula", forKey: "lightTheme") // a dark theme
        store.set(500.0, forKey: "fontSize")
        store.set("sideways", forKey: "contentWidth")
        let settings = ViewerSettings(defaults: store)
        #expect(settings.lightThemeID == Theme.defaultLightID)
        #expect(settings.fontSize == 32)
        #expect(settings.width == .medium)
    }

    @Test func zoomStepsThroughTheSizesAndStopsAtTheEnds() {
        var settings = ViewerSettings()
        settings.zoomIn()
        #expect(settings.fontSize == 17)
        settings.zoomOut()
        settings.zoomOut()
        #expect(settings.fontSize == 15)
        for _ in 0..<40 { settings.zoomIn() }
        #expect(settings.fontSize == 32)
        #expect(!settings.canZoomIn)
        for _ in 0..<40 { settings.zoomOut() }
        #expect(settings.fontSize == 10)
        #expect(!settings.canZoomOut)
    }

    @Test func fontNamesAreQuotedNotTrusted() {
        var settings = ViewerSettings()
        settings.bodyFont = "Evil\"; } body { display: none } \\"
        #expect(settings.bodyFontCSS.hasPrefix("\"Evil\\\"; } body { display: none } \\\\\", "))
        settings.codeFont = "JetBrains Mono"
        #expect(settings.codeFontCSS.hasPrefix("\"JetBrains Mono\", ui-monospace"))
        settings.bodyFont = ViewerSettings.serifFont
        #expect(settings.bodyFontCSS.hasPrefix("ui-serif"))
    }

    @Test func pageOptionsAreJSON() throws {
        var settings = ViewerSettings()
        settings.themeID = "nord"
        let options = settings.pageOptions(systemIsDark: false)
        let data = try JSONSerialization.data(withJSONObject: options)
        let back = try #require(JSONSerialization.jsonObject(with: data) as? [String: Any])
        let theme = try #require(back["theme"] as? [String: Any])
        #expect(theme["id"] as? String == "nord")
        #expect(theme["dark"] as? Bool == true)
        #expect(theme["codeStyle"] as? String == "nord")
        #expect(back["fontSize"] as? Double == 16)
        #expect(back["maxWidth"] as? String == "54rem")
        #expect(back["remoteImages"] as? Bool == false)
    }
}

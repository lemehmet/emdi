import AppKit
import EmdiCore
import Observation

/// The app's one copy of the settings, kept in the user defaults. Every
/// window redraws when it changes.
@MainActor
@Observable
final class SettingsStore {
    static let shared = SettingsStore(defaults: .standard)
    static let didChange = Notification.Name("EmdiSettingsDidChange")

    @ObservationIgnored private let defaults: UserDefaults

    var settings: ViewerSettings {
        didSet {
            guard settings != oldValue else { return }
            settings.save(to: defaults)
            NotificationCenter.default.post(name: Self.didChange, object: self)
        }
    }

    init(defaults: UserDefaults) {
        self.defaults = defaults
        settings = ViewerSettings(defaults: defaults)
    }

    /// Whether the system, not a window, is showing a dark appearance.
    static var systemIsDark: Bool {
        NSApp.effectiveAppearance.bestMatch(from: [.aqua, .darkAqua]) == .darkAqua
    }
}

import Foundation

/// A colour theme: the page's own colours, and the highlight.js stylesheet
/// that colours code in the same scheme. The stylesheets are the ones
/// scripts/vendor-web.sh copies into Vendor/WebLibs/hljs; a test checks every
/// theme here names one that exists.
public struct Theme: Identifiable, Equatable, Sendable {
    public let id: String
    public let name: String
    public let isDark: Bool
    /// CSS colours, as `#rrggbb`.
    public let background: String
    public let text: String
    public let muted: String
    public let link: String
    public let border: String
    /// Behind code, inline and fenced.
    public let codeBackground: String
    /// The highlight.js stylesheet's name, without `.min.css`.
    public let codeStyle: String

    public static let defaultLightID = "github"
    public static let defaultDarkID = "github-dark"

    public static let all: [Theme] = [
        Theme(id: "github", name: "GitHub Light", isDark: false, background: "#ffffff", text: "#1f2328", muted: "#59636e",
              link: "#0969da", border: "#d1d9e0", codeBackground: "#f6f8fa", codeStyle: "github"),
        Theme(id: "github-dark", name: "GitHub Dark", isDark: true, background: "#0d1117", text: "#f0f6fc", muted: "#9198a1",
              link: "#4493f8", border: "#3d444d", codeBackground: "#151b23", codeStyle: "github-dark"),
        Theme(id: "xcode", name: "Xcode Light", isDark: false, background: "#ffffff", text: "#262626", muted: "#5d6c79",
              link: "#0f68a0", border: "#e0e0e0", codeBackground: "#f4f4f4", codeStyle: "xcode"),
        Theme(id: "solarized-light", name: "Solarized Light", isDark: false, background: "#fdf6e3", text: "#586e75", muted: "#93a1a1",
              link: "#268bd2", border: "#e4dcc4", codeBackground: "#eee8d5", codeStyle: "solarized-light"),
        Theme(id: "solarized-dark", name: "Solarized Dark", isDark: true, background: "#002b36", text: "#93a1a1", muted: "#657b83",
              link: "#268bd2", border: "#0f4b5a", codeBackground: "#073642", codeStyle: "solarized-dark"),
        Theme(id: "one-light", name: "One Light", isDark: false, background: "#fafafa", text: "#383a42", muted: "#8a8b91",
              link: "#4078f2", border: "#e0e0e2", codeBackground: "#f0f0f1", codeStyle: "atom-one-light"),
        Theme(id: "one-dark", name: "One Dark", isDark: true, background: "#282c34", text: "#abb2bf", muted: "#7f848e",
              link: "#61afef", border: "#3e4451", codeBackground: "#21252b", codeStyle: "atom-one-dark"),
        Theme(id: "gruvbox-light", name: "Gruvbox Light", isDark: false, background: "#fbf1c7", text: "#3c3836", muted: "#7c6f64",
              link: "#076678", border: "#d5c4a1", codeBackground: "#ebdbb2", codeStyle: "gruvbox-light-medium"),
        Theme(id: "gruvbox-dark", name: "Gruvbox Dark", isDark: true, background: "#282828", text: "#ebdbb2", muted: "#a89984",
              link: "#83a598", border: "#504945", codeBackground: "#32302f", codeStyle: "gruvbox-dark-medium"),
        Theme(id: "tokyo-night-light", name: "Tokyo Night Light", isDark: false, background: "#d5d6db", text: "#343b59", muted: "#6c6e75",
              link: "#34548a", border: "#c1c2c7", codeBackground: "#cbccd1", codeStyle: "tokyo-night-light"),
        Theme(id: "tokyo-night", name: "Tokyo Night", isDark: true, background: "#1a1b26", text: "#a9b1d6", muted: "#737aa2",
              link: "#7aa2f7", border: "#2f3549", codeBackground: "#16161e", codeStyle: "tokyo-night-dark"),
        Theme(id: "rose-pine-dawn", name: "Rosé Pine Dawn", isDark: false, background: "#faf4ed", text: "#575279", muted: "#797593",
              link: "#286983", border: "#dfdad9", codeBackground: "#f2e9e1", codeStyle: "rose-pine-dawn"),
        Theme(id: "rose-pine", name: "Rosé Pine", isDark: true, background: "#191724", text: "#e0def4", muted: "#908caa",
              link: "#9ccfd8", border: "#26233a", codeBackground: "#1f1d2e", codeStyle: "rose-pine"),
        Theme(id: "dracula", name: "Dracula", isDark: true, background: "#282a36", text: "#f8f8f2", muted: "#8b95bd",
              link: "#8be9fd", border: "#44475a", codeBackground: "#21222c", codeStyle: "dracula"),
        Theme(id: "nord", name: "Nord", isDark: true, background: "#2e3440", text: "#d8dee9", muted: "#8f9aae",
              link: "#88c0d0", border: "#434c5e", codeBackground: "#3b4252", codeStyle: "nord"),
        Theme(id: "monokai", name: "Monokai", isDark: true, background: "#272822", text: "#f8f8f2", muted: "#90908a",
              link: "#66d9ef", border: "#49483e", codeBackground: "#1e1f1c", codeStyle: "monokai"),
        Theme(id: "night-owl", name: "Night Owl", isDark: true, background: "#011627", text: "#d6deeb", muted: "#7e97ac",
              link: "#82aaff", border: "#1d3b53", codeBackground: "#0b2942", codeStyle: "night-owl"),
    ]

    public static var light: [Theme] { all.filter { !$0.isDark } }
    public static var dark: [Theme] { all.filter(\.isDark) }

    public static func named(_ id: String) -> Theme? { all.first { $0.id == id } }
}

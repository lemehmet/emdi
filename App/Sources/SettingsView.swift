import AppKit
import EmdiCore
import SwiftUI

struct SettingsView: View {
    @Bindable var store: SettingsStore
    @State private var isDefaultViewer = DefaultViewer.isEmdi
    @State private var editorName = ExternalEditor.currentName

    var body: some View {
        Form {
            Section("Theme") {
                Picker("Theme", selection: $store.settings.themeID) {
                    Text("Match System").tag(ViewerSettings.systemTheme)
                    Divider()
                    ForEach(Theme.light) { Text($0.name).tag($0.id) }
                    Divider()
                    ForEach(Theme.dark) { Text($0.name).tag($0.id) }
                }
                if store.settings.followsSystem {
                    Picker("In Light Mode", selection: $store.settings.lightThemeID) {
                        ForEach(Theme.light) { Text($0.name).tag($0.id) }
                    }
                    Picker("In Dark Mode", selection: $store.settings.darkThemeID) {
                        ForEach(Theme.dark) { Text($0.name).tag($0.id) }
                    }
                }
            }

            Section("Text") {
                Picker("Font", selection: $store.settings.bodyFont) {
                    Text("System").tag(ViewerSettings.systemFont)
                    Text("System Serif").tag(ViewerSettings.serifFont)
                    Text("System Rounded").tag(ViewerSettings.roundedFont)
                    Text("System Monospaced").tag(ViewerSettings.monospacedFont)
                    Divider()
                    ForEach(FontFamilies.all, id: \.self) { Text($0).tag($0) }
                }
                Picker("Code Font", selection: $store.settings.codeFont) {
                    Text("System Monospaced").tag(ViewerSettings.systemFont)
                    Divider()
                    ForEach(FontFamilies.fixedPitch, id: \.self) { Text($0).tag($0) }
                }
                Picker("Size", selection: $store.settings.fontSize) {
                    ForEach(ViewerSettings.fontSizes, id: \.self) { Text("\(Int($0)) pt").tag($0) }
                }
                Picker("Width", selection: $store.settings.width) {
                    ForEach(ContentWidth.allCases, id: \.self) { Text($0.name).tag($0) }
                }
            }

            Section {
                Toggle("Load remote images", isOn: $store.settings.remoteImages)
            } footer: {
                Text("Off, a document is shown without any network request. Images stored beside the document always show.")
                    .font(.footnote).foregroundStyle(.secondary).frame(maxWidth: .infinity, alignment: .leading)
            }

            Section("Files") {
                LabeledContent("Markdown files open with") {
                    if isDefaultViewer {
                        Text("Emdi").foregroundStyle(.secondary)
                    } else {
                        Button("Make Emdi the Default") {
                            DefaultViewer.makeEmdi { _ in isDefaultViewer = DefaultViewer.isEmdi }
                        }
                    }
                }
                LabeledContent("Open in Editor uses") {
                    HStack {
                        Text(editorName).foregroundStyle(.secondary)
                        Button("Choose…") {
                            if ExternalEditor.choose() { editorName = ExternalEditor.currentName }
                        }
                    }
                }
            }
        }
        .formStyle(.grouped)
        .frame(width: 460)
        .fixedSize(horizontal: false, vertical: true)
        .onReceive(NotificationCenter.default.publisher(for: NSApplication.didBecomeActiveNotification)) { _ in
            isDefaultViewer = DefaultViewer.isEmdi
            editorName = ExternalEditor.currentName
        }
    }
}

/// The font families installed on this Mac, read once.
@MainActor
enum FontFamilies {
    static let all: [String] = NSFontManager.shared.availableFontFamilies.filter { !$0.hasPrefix(".") }

    static let fixedPitch: [String] = all.filter { family in
        NSFontManager.shared.font(withFamily: family, traits: [], weight: 5, size: 12)?.isFixedPitch == true
    }
}

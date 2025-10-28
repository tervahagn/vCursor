import SwiftUI

struct SettingsView: View {
    @EnvironmentObject var prefs: PreferencesStore
    var body: some View {
        Form {
            Section(header: Text("Highlight")) {
                Toggle("Enable", isOn: $prefs.enabled)
                    .onChange(of: prefs.enabled) { _ in AppCoordinator.shared.applyEnabled() }
                Picker("Shape", selection: $prefs.shapeRaw) {
                    ForEach(HighlightShape.allCases) { s in Text(s.rawValue.capitalized).tag(s.rawValue) }
                }
                .onChange(of: prefs.shapeRaw) { _ in AppCoordinator.shared.overlay.updateAppearance() }
                HStack { Text("Size"); Slider(value: $prefs.size, in: 24...240) }
                    .onChange(of: prefs.size) { _ in AppCoordinator.shared.overlay.updateAppearance() }
                HStack { Text("Opacity"); Slider(value: $prefs.opacity, in: 0.05...1.0) }
                    .onChange(of: prefs.opacity) { _ in AppCoordinator.shared.overlay.updateAppearance() }
                ColorPicker("Color", selection: Binding(
                    get: { Color(nsColor: prefs.color) },
                    set: { c in
                        prefs.setColor(NSColor(c))
                        AppCoordinator.shared.overlay.updateAppearance()
                    }
                ))
                .onChange(of: prefs.colorRed) { _ in AppCoordinator.shared.overlay.updateAppearance() }
                .onChange(of: prefs.colorGreen) { _ in AppCoordinator.shared.overlay.updateAppearance() }
                .onChange(of: prefs.colorBlue) { _ in AppCoordinator.shared.overlay.updateAppearance() }
                Toggle("Click Animation", isOn: $prefs.clickAnimation)
            }
            Section(header: Text("Presentation")) {
                Toggle("Spotlight Mode", isOn: $prefs.spotlight)
                HStack { Text("Dim"); Slider(value: $prefs.spotlightDim, in: 0.2...0.9) }
                Toggle("Keystroke HUD", isOn: $prefs.showKeystrokes)
            }
            Section(header: Text("Hotkey")) {
                HotkeyRecorderView()
                Text("Use the hotkey to toggle the highlight instantly.")
                    .font(.caption)
                    .foregroundColor(.secondary)
            }
            Section(header: Text("Permissions")) {
                Button("Open Accessibility Settings") { AppCoordinator.shared.promptAccessibility() }
                Text("vCursor needs Input Monitoring / Accessibility to track mouse and key events.")
                    .font(.caption)
                    .foregroundColor(.secondary)
            }
        }
        .padding()
    }
}

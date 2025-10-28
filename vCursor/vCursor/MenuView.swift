import SwiftUI
import AppKit
import UniformTypeIdentifiers

struct MenuView: View {
    @EnvironmentObject var prefs: PreferencesStore
    @State private var selectedPreset: String = "Custom"

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            Toggle("Enable Highlight", isOn: $prefs.enabled)
                .onChange(of: prefs.enabled) { _ in
                    AppCoordinator.shared.applyEnabled()
                }

            // Presets row
            HStack {
                Text("Preset")
                Spacer()
                Picker("", selection: $selectedPreset) {
                    Text("Custom").tag("Custom")
                    ForEach(PresetManager.shared.builtins) { preset in
                        Text(preset.name).tag(preset.name)
                    }
                }
                .onAppear { selectedPreset = prefs.activePresetName }
                .onChange(of: selectedPreset) { name in
                    guard name != "Custom",
                          let p = PresetManager.shared.builtins.first(where: {$0.name == name}) else { return }
                    PresetManager.shared.apply(p, to: prefs)
                }
                Button("Export…") {
                    let pnl = NSSavePanel()
                    pnl.allowedContentTypes = [UTType.json]
                    pnl.nameFieldStringValue = "\(prefs.activePresetName).json"
                    pnl.begin { resp in
                        if resp == .OK, let url = pnl.url {
                            try? PresetManager.shared.exportCurrent(from: prefs, to: url)
                        }
                    }
                }
                Button("Import…") {
                    let pnl = NSOpenPanel()
                    pnl.allowedContentTypes = [UTType.json]
                    pnl.begin { resp in
                        if resp == .OK, let url = pnl.url {
                            try? PresetManager.shared.importPreset(from: url, to: prefs)
                            selectedPreset = prefs.activePresetName
                        }
                    }
                }
            }

            // Shape / Size / Opacity / Color
            Picker("Shape", selection: $prefs.shapeRaw) {
                ForEach(HighlightShape.allCases) { s in Text(s.rawValue.capitalized).tag(s.rawValue) }
            }.onChange(of: prefs.shapeRaw) { _ in AppCoordinator.shared.overlay.updateAppearance() }

            HStack { Text("Size"); Slider(value: $prefs.size, in: 24...240, step: 1) }
                .onChange(of: prefs.size) { _ in AppCoordinator.shared.overlay.updateAppearance() }

            HStack { Text("Opacity"); Slider(value: $prefs.opacity, in: 0.05...1.0, step: 0.01) }
                .onChange(of: prefs.opacity) { _ in AppCoordinator.shared.overlay.updateAppearance() }

            ColorPicker("Color", selection: Binding(
                get: { Color(red: prefs.colorRed, green: prefs.colorGreen, blue: prefs.colorBlue) },
                set: { c in
                    if let nsColor = NSColor(c).usingColorSpace(.sRGB) {
                        prefs.colorRed = nsColor.redComponent
                        prefs.colorGreen = nsColor.greenComponent
                        prefs.colorBlue = nsColor.blueComponent
                        prefs.objectWillChange.send()
                        AppCoordinator.shared.overlay.updateAppearance()
                    }
                }
            ))
            .onChange(of: prefs.colorRed) { _ in AppCoordinator.shared.overlay.updateAppearance() }
            .onChange(of: prefs.colorGreen) { _ in AppCoordinator.shared.overlay.updateAppearance() }
            .onChange(of: prefs.colorBlue) { _ in AppCoordinator.shared.overlay.updateAppearance() }

            // Click effects
            Toggle("Click Animation", isOn: $prefs.clickAnimation)
            Picker("Effect", selection: $prefs.clickEffectStyleRaw) {
                ForEach(ClickEffectStyle.allCases) { s in Text(s.rawValue).tag(s.rawValue) }
            }
            Toggle("Double-click burst", isOn: $prefs.effectDoubleBurst)
            Toggle("Left/Right variant", isOn: $prefs.effectLeftRightVariant)

            Divider().padding(.vertical, 6)

            // Spotlight controls
            Toggle("Spotlight Mode", isOn: $prefs.spotlight)
                .onChange(of: prefs.spotlight) { _ in AppCoordinator.shared.spotlight.setEnabled(prefs.spotlight) }
            HStack { Text("Dim"); Slider(value: $prefs.spotlightDim, in: 0.2...0.9, step: 0.01) }
                .onChange(of: prefs.spotlightDim) { _ in AppCoordinator.shared.spotlight.updateDim() }
            HStack { Text("Spotlight Radius"); Slider(value: $prefs.spotlightRadius, in: 80...400, step: 1) }
                .onChange(of: prefs.spotlightRadius) { _ in AppCoordinator.shared.spotlight.applyParameters() }

            // Keystroke HUD controls
            Toggle("Keystroke HUD", isOn: $prefs.showKeystrokes)
                .onChange(of: prefs.showKeystrokes) { _ in AppCoordinator.shared.keystrokes.setEnabled(prefs.showKeystrokes) }
            Toggle("Modifiers only", isOn: $prefs.hudModifiersOnly)
            HStack {
                Text("Blacklist (comma)")
                TextField("e.g. Esc, Backspace", text: $prefs.hudBlacklistRaw)
                    .textFieldStyle(.roundedBorder)
            }
            HStack { Text("Max chord"); Stepper(value: $prefs.hudMaxChord, in: 1...8) { Text("\(prefs.hudMaxChord)") } }
            HStack { Text("HUD Offset X"); Slider(value: $prefs.hudOffsetX, in: -80...80, step: 1) }
            HStack { Text("HUD Offset Y"); Slider(value: $prefs.hudOffsetY, in: -80...80, step: 1) }

            Divider().padding(.vertical, 6)

            // Magnifier
            Toggle("Hold-to-Show Magnifier", isOn: $prefs.loupeEnabled)
            HStack { Text("Scale"); Slider(value: $prefs.loupeScale, in: 1.5...4.0, step: 0.1); Text(String(format: "×%.1f", prefs.loupeScale)).frame(width: 44) }
            HStack { Text("Size"); Slider(value: $prefs.loupeSize, in: 120...260, step: 2) }

            Divider().padding(.vertical, 6)

            // Profiles
            Toggle("Per-app Profiles", isOn: $prefs.profilesEnabled)
                .onChange(of: prefs.profilesEnabled) { _ in AppCoordinator.shared.profiles.setEnabled(prefs.profilesEnabled) }

            Divider()
            HotkeyRecorderView()
            Button("Open Settings…") { NSApp.sendAction(Selector(("showPreferencesWindow:")), to: nil, from: nil) }
            Button("Quit vCursor") { NSApp.terminate(nil) }
        }
        .padding(12)
        .frame(width: 360)
    }
}

import SwiftUI
import Combine
import Carbon

enum HighlightShape: String, CaseIterable, Identifiable {
    case circle, square, triangle
    var id: String { rawValue }
}

enum ClickEffectStyle: String, CaseIterable, Identifiable {
    case pulse, ripple, pulseAndRipple
    var id: String { rawValue }
}

final class PreferencesStore: ObservableObject {
    static let shared = PreferencesStore()

    // Must-haves
    @AppStorage("enabled")         var enabled: Bool = true
    @AppStorage("shape")           var shapeRaw: String = HighlightShape.circle.rawValue
    @AppStorage("size")            var size: Double = 80
    @AppStorage("opacity")         var opacity: Double = 0.6
    @AppStorage("colorRed")        var colorRed: Double = 1
    @AppStorage("colorGreen")      var colorGreen: Double = 0.9
    @AppStorage("colorBlue")       var colorBlue: Double = 0.2
    @AppStorage("clickAnimation")  var clickAnimation: Bool = true

    // Nice-to-haves — Spotlight
    @AppStorage("spotlight")       var spotlight: Bool = false
    @AppStorage("spotlightDim")    var spotlightDim: Double = 0.65
    @AppStorage("spotlightRadius") var spotlightRadius: Double = 160

    // Nice-to-haves — Keystroke HUD
    @AppStorage("showKeystrokes")   var showKeystrokes: Bool = false
    @AppStorage("hudModifiersOnly") var hudModifiersOnly: Bool = false
    @AppStorage("hudBlacklist")     var hudBlacklistRaw: String = ""
    @AppStorage("hudMaxChord")      var hudMaxChord: Int = 4
    @AppStorage("hudOffsetX")       var hudOffsetX: Double = 18
    @AppStorage("hudOffsetY")       var hudOffsetY: Double = -18

    // Effects
    @AppStorage("clickEffectStyle")   var clickEffectStyleRaw: String = ClickEffectStyle.pulse.rawValue
    @AppStorage("effectDoubleBurst")  var effectDoubleBurst: Bool = false
    @AppStorage("effectLeftRightVariant") var effectLeftRightVariant: Bool = false

    // Presets
    @AppStorage("activePresetName") var activePresetName: String = "Custom"

    // Magnifier (prototype)
    @AppStorage("loupeEnabled") var loupeEnabled: Bool = false
    @AppStorage("loupeHotkeyKeyCode") var loupeHotkeyKeyCode: Int = 46 /* 'M' */
    @AppStorage("loupeHotkeyModifiers") var loupeHotkeyModifiers: Int = Int(cmdKey) | Int(optionKey)
    @AppStorage("loupeScale") var loupeScale: Double = 2.0
    @AppStorage("loupeSize") var loupeSize: Double = 160

    // Profiles
    @AppStorage("profilesEnabled") var profilesEnabled: Bool = false

    // Global hotkey (toggle highlight)
    @AppStorage("hotkeyKeyCode")   var hotkeyKeyCode: Int = 18 /* '1' */
    @AppStorage("hotkeyModifiers") var hotkeyModifiers: Int = Int(cmdKey)

    // Derived
    var color: NSColor { NSColor(srgbRed: colorRed, green: colorGreen, blue: colorBlue, alpha: 1) }
    var shape: HighlightShape { HighlightShape(rawValue: shapeRaw) ?? .circle }
    var clickEffectStyle: ClickEffectStyle { ClickEffectStyle(rawValue: clickEffectStyleRaw) ?? .pulse }

    var hudBlacklist: [String] {
        get { hudBlacklistRaw.split(separator: ",").map { $0.trimmingCharacters(in: .whitespaces) }.filter{ !$0.isEmpty } }
        set { hudBlacklistRaw = newValue.joined(separator: ",") }
    }

    func setColor(_ nscolor: NSColor) {
        let c = nscolor.usingColorSpace(.sRGB) ?? nscolor
        colorRed = c.redComponent
        colorGreen = c.greenComponent
        colorBlue = c.blueComponent
        objectWillChange.send()
    }
}

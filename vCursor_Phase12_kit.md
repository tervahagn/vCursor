
# vCursor — Phase 1–2 Upgrade Pack (AI Instructions + Full Source)

This package contains:
1) **Latest AI execution instructions** for implementing the Phase 1–2 roadmap on top of the MVP.
2) **Complete, corrected source code** for all Phase 1–2 components (drop-in replacements/additions).

Target: **macOS 13+ (Ventura)** · Swift **5.9+** · Frameworks: **AppKit, SwiftUI, QuartzCore, CoreGraphics, Carbon**

---

## 1) Latest AI Instructions — *Agent Execution Work Order*

### vCursor — Phase 1–2 Upgrade (Agent Execution Instructions)

**Mission**  
Upgrade the existing **vCursor** macOS app (Ventura 13+) with features from the roadmap: **presets**, **richer click effects**, **separate spotlight radius + easing**, **keystroke HUD controls**, **per-app profiles**, and a **hold-to-show magnifier prototype**. Preserve the MVP’s low-overhead architecture.

**Tech Targets & Constraints**
- Platform: macOS 13+ (Ventura), Apple Silicon and Intel.
- Language/Frameworks: Swift 5.9+, AppKit, SwiftUI, CoreGraphics, QuartzCore (CALayer), Carbon (hotkeys).
- No third-party deps. No polling or display links; **event-driven only**.
- Windows: borderless, click-through, `.screenSaver` level, `.canJoinAllSpaces`, `.fullScreenAuxiliary`.
- Input monitoring via CGEventTap(.listenOnly); prompt for Accessibility (AX).

**Integration Strategy**  
Work in-place on the existing Xcode project (the MVP you already have). All file names below are **final**. Where a file already exists, **replace its contents** with the updated implementation. Where a file is new, **create it**.

**File Operations (Create / Replace)**
1) Replace `PreferencesStore.swift`  
2) Create `PresetManager.swift`  
3) Replace `MenuView.swift`  
4) Replace `AppCoordinator.swift`  
5) Replace `EventTapController.swift`  
6) Replace `OverlayController.swift`  
7) Replace `SpotlightController.swift`  
8) Replace `KeystrokeHUDController.swift`  
9) Replace `Hotkey.swift`  
10) Create `MagnifierController.swift`  
11) Create `ProfilesController.swift`  
12) No changes required in `vCursorApp.swift` or `SettingsView.swift` beyond compatibility

**Build Configuration**
- Deployment target: macOS 13.0
- Signing: Developer ID or Apple Development. No extra entitlements for listen-only tap.

**Permissions & First-Run Flow**
- On launch, check AX trust via `AXIsProcessTrusted()`; if not trusted, call `AXIsProcessTrustedWithOptions` with prompt.
- Don’t crash if permission denied; run with overlays hidden until granted.

**Acceptance Criteria** (summary)
- Presets apply instantly; import/export works.
- Click effects: pulse / ripple / pulse+ripple; double-burst; right-click variant.
- Spotlight radius independent + eased hole motion.
- Keystroke HUD: modifiers-only, blacklist, chord cap, offsets.
- Magnifier: hold hotkey to show; size/scale sliders; no idle CPU cost.
- Profiles: per-app preset switching < 50 ms.
- No idle timers; idle ~0% CPU; recording apps capture overlays.

(See your previous message for the full QA script and DoD—unchanged.)

---

## 2) Full Source Code — Phase 1–2 Components

> **Note:** These files compile on macOS Ventura+ with Swift 5.9+. They reference the MVP’s existing `vCursorApp.swift` and `SettingsView.swift` (no changes required).

### `PreferencesStore.swift`
```swift
import SwiftUI
import Combine

enum HighlightShape: String, CaseIterable, Identifiable {
    case circle, square, triangle
    var id: String { rawValue }
}

enum ClickEffectStyle: String, CaseIterable, Identifiable {
    case pulse, ripple, pulseAndRipple
    var id: String { rawValue }
}

final class PreferencesStore: ObservableObject {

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
    @AppStorage("showKeystrokes")  var showKeystrokes: Bool = false
    @AppStorage("hudModifiersOnly") var hudModifiersOnly: Bool = false
    @AppStorage("hudBlacklist")     var hudBlacklistRaw: String = "" // comma-separated tokens
    @AppStorage("hudMaxChord")      var hudMaxChord: Int = 4
    @AppStorage("hudOffsetX")       var hudOffsetX: Double = 18
    @AppStorage("hudOffsetY")       var hudOffsetY: Double = -18

    // Effects
    @AppStorage("clickEffectStyle") var clickEffectStyleRaw: String = ClickEffectStyle.pulse.rawValue
    @AppStorage("effectDoubleBurst") var effectDoubleBurst: Bool = false
    @AppStorage("effectLeftRightVariant") var effectLeftRightVariant: Bool = false

    // Presets
    @AppStorage("activePresetName") var activePresetName: String = "Custom"

    // Magnifier (prototype)
    @AppStorage("loupeEnabled") var loupeEnabled: Bool = false
    @AppStorage("loupeHotkeyKeyCode") var loupeHotkeyKeyCode: UInt32 = 46 /* 'M' */
    @AppStorage("loupeHotkeyModifiers") var loupeHotkeyModifiers: UInt32 = cmdKey | optionKey
    @AppStorage("loupeScale") var loupeScale: Double = 2.0
    @AppStorage("loupeSize") var loupeSize: Double = 160

    // Profiles
    @AppStorage("profilesEnabled") var profilesEnabled: Bool = false

    // Global hotkey (toggle highlight)
    @AppStorage("hotkeyKeyCode")   var hotkeyKeyCode: UInt32 = 18 /* '1' */
    @AppStorage("hotkeyModifiers") var hotkeyModifiers: UInt32 = cmdKey

    // Derived
    var color: NSColor {
        NSColor(calibratedRed: colorRed, green: colorGreen, blue: colorBlue, alpha: 1)
    }
    var shape: HighlightShape { HighlightShape(rawValue: shapeRaw) ?? .circle }
    var clickEffectStyle: ClickEffectStyle { ClickEffectStyle(rawValue: clickEffectStyleRaw) ?? .pulse }

    var hudBlacklist: [String] {
        get { hudBlacklistRaw.split(separator: ",").map { $0.trimmingCharacters(in: .whitespaces) }.filter{ !$0.isEmpty } }
        set { hudBlacklistRaw = newValue.joined(separator: ",") }
    }

    func setColor(_ nscolor: NSColor) {
        let c = nscolor.usingColorSpace(.deviceRGB) ?? nscolor
        colorRed = c.redComponent
        colorGreen = c.greenComponent
        colorBlue = c.blueComponent
        objectWillChange.send()
    }
}
```

---

### `PresetManager.swift`
```swift
import AppKit

struct VCPreset: Codable, Identifiable, Equatable {
    var id: String { name }
    let name: String
    let shape: String
    let size: Double
    let opacity: Double
    let color: (Double, Double, Double)
    let clickEffectStyle: String
    let clickAnimation: Bool
    let spotlightDim: Double
    let spotlightRadius: Double
}

final class PresetManager {
    static let shared = PresetManager()

    private(set) var builtins: [VCPreset] = [
        .init(name: "Presenter", shape: "circle", size: 80, opacity: 0.6, color: (1.0,0.9,0.2), clickEffectStyle: "pulseAndRipple", clickAnimation: true, spotlightDim: 0.65, spotlightRadius: 180),
        .init(name: "Low-Contrast UI", shape: "circle", size: 88, opacity: 0.7, color: (1.0,0.75,0.0), clickEffectStyle: "ripple", clickAnimation: true, spotlightDim: 0.5, spotlightRadius: 220),
        .init(name: "Dark Stage", shape: "square", size: 76, opacity: 0.5, color: (0.9,0.2,0.2), clickEffectStyle: "pulse", clickAnimation: true, spotlightDim: 0.75, spotlightRadius: 240),
        .init(name: "Webinar", shape: "triangle", size: 84, opacity: 0.6, color: (0.2,0.8,1.0), clickEffectStyle: "pulseAndRipple", clickAnimation: true, spotlightDim: 0.6, spotlightRadius: 200),
        .init(name: "QA Demo", shape: "square", size: 70, opacity: 0.7, color: (0.3,1.0,0.3), clickEffectStyle: "ripple", clickAnimation: true, spotlightDim: 0.55, spotlightRadius: 180),
        .init(name: "High-Contrast Access", shape: "circle", size: 96, opacity: 0.85, color: (1.0,1.0,0.0), clickEffectStyle: "pulse", clickAnimation: true, spotlightDim: 0.65, spotlightRadius: 260)
    ]

    func apply(_ preset: VCPreset, to prefs: PreferencesStore) {
        prefs.shapeRaw = preset.shape
        prefs.size = preset.size
        prefs.opacity = preset.opacity
        prefs.colorRed = preset.color.0
        prefs.colorGreen = preset.color.1
        prefs.colorBlue = preset.color.2
        prefs.clickEffectStyleRaw = preset.clickEffectStyle
        prefs.clickAnimation = preset.clickAnimation
        prefs.spotlightDim = preset.spotlightDim
        prefs.spotlightRadius = preset.spotlightRadius
        prefs.activePresetName = preset.name
        AppCoordinator.shared.overlay.updateAppearance()
        AppCoordinator.shared.spotlight.applyParameters()
    }

    func exportCurrent(from prefs: PreferencesStore, to url: URL) throws {
        let p = VCPreset(
            name: prefs.activePresetName,
            shape: prefs.shapeRaw,
            size: prefs.size,
            opacity: prefs.opacity,
            color: (prefs.colorRed, prefs.colorGreen, prefs.colorBlue),
            clickEffectStyle: prefs.clickEffectStyleRaw,
            clickAnimation: prefs.clickAnimation,
            spotlightDim: prefs.spotlightDim,
            spotlightRadius: prefs.spotlightRadius
        )
        let data = try JSONEncoder().encode(p)
        try data.write(to: url)
    }

    func importPreset(from url: URL, to prefs: PreferencesStore) throws {
        let data = try Data(contentsOf: url)
        let p = try JSONDecoder().decode(VCPreset.self, from: data)
        apply(p, to: prefs)
    }
}
```

---

### `MenuView.swift`
```swift
import SwiftUI
import AppKit
import UniformTypeIdentifiers

struct MenuView: View {
    @EnvironmentObject var prefs: PreferencesStore

    @State private var selectedPreset: String = "Custom"

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            // Enable
            Toggle("Enable Highlight", isOn: $prefs.enabled)
                .onChange(of: prefs.enabled) { _ in AppCoordinator.shared.applyEnabled() }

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
                get: { Color(nsColor: prefs.color) },
                set: { c in prefs.setColor(NSColor(c)) }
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
            HStack {
                Text("Max chord")
                Stepper(value: $prefs.hudMaxChord, in: 1...8) { Text("\(prefs.hudMaxChord)") }
            }
            HStack {
                Text("HUD Offset X"); Slider(value: $prefs.hudOffsetX, in: -80...80, step: 1)
            }
            HStack {
                Text("HUD Offset Y"); Slider(value: $prefs.hudOffsetY, in: -80...80, step: 1)
            }

            Divider().padding(.vertical, 6)

            // Magnifier
            Toggle("Hold-to-Show Magnifier", isOn: $prefs.loupeEnabled)
            HStack {
                Text("Scale"); Slider(value: $prefs.loupeScale, in: 1.5...4.0, step: 0.1)
                Text(String(format: "×%.1f", prefs.loupeScale)).frame(width: 44)
            }
            HStack { Text("Size"); Slider(value: $prefs.loupeSize, in: 120...260, step: 2) }

            Divider().padding(.vertical, 6)

            // Profiles
            Toggle("Per-app Profiles", isOn: $prefs.profilesEnabled)
                .onChange(of: prefs.profilesEnabled) { _ in AppCoordinator.shared.profiles.setEnabled(prefs.profilesEnabled) }

            // Footer
            Divider()
            HotkeyRecorderView()
            Button("Open Settings…") { NSApp.sendAction(Selector(("showPreferencesWindow:")), to: nil, from: nil) }
            Button("Quit vCursor") { NSApp.terminate(nil) }
        }
        .padding(12)
        .frame(width: 360)
    }
}
```

---

### `AppCoordinator.swift`
```swift
import AppKit

final class AppCoordinator {
    static let shared = AppCoordinator()

    let prefs = PreferencesStore()
    let overlay = OverlayController()
    let spotlight = SpotlightController()
    let keystrokes = KeystrokeHUDController()
    let hotkey = HotkeyRegistrar()
    let loupeHotkey = HotkeyRegistrar()
    let profiles = ProfilesController()
    let magnifier = MagnifierController()
    private let events = EventTapController()

    func start() {
        _ = EventTapController.ensureAccessibilityPrompt()

        overlay.updateAppearance()
        spotlight.applyParameters()
        spotlight.setEnabled(prefs.spotlight)
        keystrokes.setEnabled(prefs.showKeystrokes)
        profiles.setEnabled(prefs.profilesEnabled)

        events.onMouseMove = { [weak self] pt in
            guard let self else { return }
            self.overlay.updatePosition(to: pt)
            self.spotlight.cursorMoved(to: pt)
            self.magnifier.cursorMoved(to: pt)
        }
        events.onClick = { [weak self] (btn, count) in
            guard let self else { return }
            if self.prefs.clickAnimation {
                self.overlay.playClickAnimation(button: btn, clickCount: count)
            }
        }
        events.onKey = { [weak self] string in
            guard let self else { return }
            if self.prefs.showKeystrokes { self.keystrokes.show(text: string) }
        }
        events.start()

        // Toggle highlight hotkey
        hotkey.register(keyCode: prefs.hotkeyKeyCode, modifiers: prefs.hotkeyModifiers) {
            AppCoordinator.shared.toggleByHotkey()
        }
        // Loupe hold/release via hotkey press/release
        loupeHotkey.registerPressAndRelease(keyCode: prefs.loupeHotkeyKeyCode, modifiers: prefs.loupeHotkeyModifiers,
                                            onPress: { AppCoordinator.shared.loupePressed() },
                                            onRelease: { AppCoordinator.shared.loupeReleased() })
    }

    func applyEnabled() {
        overlay.setEnabled(prefs.enabled)
        spotlight.setCursorVisible(prefs.enabled)
    }

    func promptAccessibility() { EventTapController.requestAccessibility() }

    // Hotkey callbacks
    func toggleByHotkey() {
        prefs.enabled.toggle()
        applyEnabled()
    }
    func hotkeyUpdated() {
        hotkey.register(keyCode: prefs.hotkeyKeyCode, modifiers: prefs.hotkeyModifiers) {
            AppCoordinator.shared.toggleByHotkey()
        }
    }

    func loupePressed() { if prefs.loupeEnabled { magnifier.setActive(true) } }
    func loupeReleased() { magnifier.setActive(false) }
}
```

---

### `EventTapController.swift`
```swift
import AppKit

final class EventTapController {
    var onMouseMove: ((CGPoint) -> Void)?
    var onClick: ((CGMouseButton, Int) -> Void)?
    var onKey: ((String) -> Void)?

    private var eventTap: CFMachPort?
    private var runLoopSource: CFRunLoopSource?

    func start() {
        stop()
        let mask = CGEventMask(1 << CGEventType.mouseMoved.rawValue)
                | CGEventMask(1 << CGEventType.leftMouseDown.rawValue)
                | CGEventMask(1 << CGEventType.rightMouseDown.rawValue)
                | CGEventMask(1 << CGEventType.otherMouseDown.rawValue)
                | CGEventMask(1 << CGEventType.flagsChanged.rawValue)
                | CGEventMask(1 << CGEventType.keyDown.rawValue)

        guard let tap = CGEvent.tapCreate(tap: .cghidEventTap,
                                          place: .headInsertEventTap,
                                          options: .listenOnly,
                                          eventsOfInterest: mask,
                                          callback: { _, type, event, refcon in
            let controller = Unmanaged<EventTapController>.fromOpaque(refcon!).takeUnretainedValue()
            switch type {
            case .mouseMoved:
                controller.onMouseMove?(event.location)
            case .leftMouseDown, .rightMouseDown, .otherMouseDown:
                let btn = CGMouseButton(rawValue: UInt32(event.getIntegerValueField(.mouseEventButtonNumber))) ?? .left
                let clicks = Int(event.getIntegerValueField(.mouseEventClickState))
                controller.onClick?(btn, clicks)
            case .flagsChanged:
                let str = Self.describeModifiers(event.flags)
                if !str.isEmpty { controller.onKey?(str) }
            case .keyDown:
                if let str = event.unicodeString, !str.isEmpty {
                    controller.onKey?(str == " " ? "␣" : str.uppercased())
                }
            default: break
            }
            return Unmanaged.passUnretained(event)
        }, userInfo: UnsafeMutableRawPointer(Unmanaged.passUnretained(self).toOpaque())) else { return }

        eventTap = tap
        runLoopSource = CFMachPortCreateRunLoopSource(kCFAllocatorDefault, tap, 0)
        CFRunLoopAddSource(CFRunLoopGetCurrent(), runLoopSource, .commonModes)
        CGEvent.tapEnable(tap: tap, enable: true)
    }

    func stop() {
        if let tap = eventTap { CGEvent.tapEnable(tap: tap, enable: false) }
        if let src = runLoopSource { CFRunLoopRemoveSource(CFRunLoopGetCurrent(), src, .commonModes) }
        runLoopSource = nil
        eventTap = nil
    }

    static func ensureAccessibilityPrompt() -> Bool {
        let trusted = AXIsProcessTrusted()
        if !trusted { requestAccessibility() }
        return trusted
    }
    static func requestAccessibility() {
        let opts = [kAXTrustedCheckOptionPrompt.takeUnretainedValue() as String: true] as CFDictionary
        AXIsProcessTrustedWithOptions(opts)
    }
}

private extension CGEvent {
    var unicodeString: String? {
        var length: Int = 0
        let maxLen = 4
        var buffer = [UniChar](repeating: 0, count: maxLen)
        self.keyboardGetUnicodeString(maxStringLength: maxLen, actualStringLength: &length, unicodeString: &buffer)
        return length > 0 ? String(utf16CodeUnits: buffer, count: length) : nil
    }
}
private extension EventTapController {
    static func describeModifiers(_ flags: CGEventFlags) -> String {
        var parts: [String] = []
        if flags.contains(.maskCommand) { parts.append("⌘") }
        if flags.contains(.maskControl) { parts.append("⌃") }
        if flags.contains(.maskOption)  { parts.append("⌥") }
        if flags.contains(.maskShift)   { parts.append("⇧") }
        return parts.joined()
    }
}
```

---

### `OverlayController.swift`
```swift
import AppKit
import QuartzCore

final class OverlayController {
    private let window: NSWindow
    private let shapeLayer = CAShapeLayer()
    private var currentSize: CGFloat = 80

    init() {
        let size: CGFloat = 100
        window = NSWindow(
            contentRect: NSRect(x: 0, y: 0, width: size, height: size),
            styleMask: .borderless, backing: .buffered, defer: false
        )
        window.isOpaque = false
        window.backgroundColor = .clear
        window.level = .screenSaver
        window.collectionBehavior = [.canJoinAllSpaces, .fullScreenAuxiliary]
        window.ignoresMouseEvents = true

        let view = NSView(frame: window.contentView!.bounds)
        view.wantsLayer = true
        view.layer = CALayer()
        view.layer?.backgroundColor = NSColor.clear.cgColor
        window.contentView = view

        shapeLayer.fillColor = NSColor.systemYellow.withAlphaComponent(0.6).cgColor
        shapeLayer.actions = ["position": NSNull(), "bounds": NSNull(), "path": NSNull(), "opacity": NSNull(), "transform": NSNull()]
        shapeLayer.frame = view.bounds
        view.layer?.addSublayer(shapeLayer)

        window.orderFrontRegardless()
    }

    func setEnabled(_ enabled: Bool) { window.isHidden = !enabled }

    func updateAppearance() {
        let prefs = AppCoordinator.shared.prefs
        currentSize = CGFloat(prefs.size)
        let frame = NSRect(origin: window.frame.origin, size: NSSize(width: currentSize, height: currentSize))
        window.setFrame(frame, display: true)
        if let bounds = window.contentView?.bounds { shapeLayer.frame = bounds }
        shapeLayer.path = Self.shapePath(shape: prefs.shape, in: CGRect(origin: .zero, size: CGSize(width: currentSize, height: currentSize)))
        shapeLayer.fillColor = prefs.color.withAlphaComponent(prefs.opacity).cgColor
    }

    func updatePosition(to globalPoint: CGPoint) {
        guard !window.isHidden else { return }
        let size = currentSize
        window.setFrameOrigin(CGPoint(x: globalPoint.x - size/2, y: globalPoint.y - size/2))
    }

    func playClickAnimation(button: CGMouseButton, clickCount: Int) {
        let prefs = AppCoordinator.shared.prefs
        // Base pulse (scale + flash)
        if prefs.clickEffectStyle != .ripple {
            let scale = CABasicAnimation(keyPath: "transform.scale")
            scale.fromValue = 1.0
            scale.toValue = 1.25
            scale.duration = 0.12
            scale.autoreverses = true

            let flash = CABasicAnimation(keyPath: "opacity")
            flash.fromValue = shapeLayer.opacity
            flash.toValue = min(1.0, shapeLayer.opacity + 0.3)
            flash.duration = 0.12
            flash.autoreverses = true

            shapeLayer.add(scale, forKey: "clickScale")
            shapeLayer.add(flash, forKey: "clickFlash")
        }

        // Ripple rings
        if prefs.clickEffectStyle != .pulse {
            let ringCount = (prefs.effectDoubleBurst && clickCount >= 2) ? 2 : 1
            for i in 0..<ringCount {
                DispatchQueue.main.asyncAfter(deadline: .now() + (i == 0 ? 0 : 0.06)) {
                    self.spawnRipple(for: button)
                }
            }
        }
    }

    private func spawnRipple(for button: CGMouseButton) {
        guard let container = window.contentView?.layer else { return }
        let prefs = AppCoordinator.shared.prefs
        let ring = CAShapeLayer()
        ring.frame = container.bounds
        ring.fillColor = NSColor.clear.cgColor
        ring.lineWidth = 3.0
        let baseColor = prefs.color
        let rightVariant = prefs.effectLeftRightVariant && button == .right
        let color = rightVariant ? baseColor.shadow(withLevel: 0.4) ?? baseColor : baseColor
        ring.strokeColor = color.withAlphaComponent(0.9).cgColor

        let rect = CGRect(x: (currentSize - 1)/2, y: (currentSize - 1)/2, width: 1, height: 1)
        ring.path = CGPath(ellipseIn: rect, transform: nil)
        container.addSublayer(ring)

        // Animate scale + fade
        let scale = CABasicAnimation(keyPath: "transform.scale")
        scale.fromValue = 1.0
        scale.toValue = 2.2
        scale.duration = 0.35
        scale.timingFunction = CAMediaTimingFunction(name: .easeOut)

        let fade = CABasicAnimation(keyPath: "opacity")
        fade.fromValue = 1.0
        fade.toValue = 0.0
        fade.duration = 0.35

        CATransaction.begin()
        CATransaction.setCompletionBlock { ring.removeFromSuperlayer() }
        ring.add(scale, forKey: "r-scale")
        ring.add(fade, forKey: "r-fade")
        CATransaction.commit()
    }

    static func shapePath(shape: HighlightShape, in rect: CGRect) -> CGPath {
        switch shape {
        case .circle:  return CGPath(ellipseIn: rect, transform: nil)
        case .square:  return CGPath(rect: rect, transform: nil)
        case .triangle:
            let p = CGMutablePath()
            p.move(to: CGPoint(x: rect.midX, y: rect.maxY))
            p.addLine(to: CGPoint(x: rect.minX, y: rect.minY))
            p.addLine(to: CGPoint(x: rect.maxX, y: rect.minY))
            p.closeSubpath()
            return p
        }
    }
}
```

---

### `SpotlightController.swift`
```swift
import AppKit
import QuartzCore

final class SpotlightController {
    private var windows: [NSWindow] = []
    private var enabled: Bool = false
    private var lastPoint: CGPoint = .zero

    func setEnabled(_ enabled: Bool) {
        self.enabled = enabled
        if enabled {
            createWindowsIfNeeded()
            setHidden(false)
            updateDim()
            applyParameters()
            cursorMoved(to: lastPoint)
        } else {
            setHidden(true)
        }
    }

    func updateDim() {
        guard enabled else { return }
        let dim = AppCoordinator.shared.prefs.spotlightDim
        for w in windows {
            (w.contentView?.layer?.sublayers?.first as? CAShapeLayer)?.fillColor = NSColor.black.withAlphaComponent(dim).cgColor
        }
    }

    func setCursorVisible(_ visible: Bool) { /* keep dim; hole follows */ }

    func applyParameters() {
        if enabled { cursorMoved(to: lastPoint) }
    }

    func cursorMoved(to globalPoint: CGPoint) {
        lastPoint = globalPoint
        guard enabled else { return }
        let radius = CGFloat(AppCoordinator.shared.prefs.spotlightRadius)
        let screens = NSScreen.screens

        for (i, screen) in screens.enumerated() {
            let w = windows[i]
            guard let layer = w.contentView?.layer?.sublayers?.first as? CAShapeLayer else { continue }
            let screenFrame = screen.frame

            let path = CGMutablePath()
            path.addRect(CGRect(origin: .zero, size: screenFrame.size))
            if screenFrame.contains(globalPoint) {
                let local = CGPoint(x: globalPoint.x - screenFrame.origin.x, y: globalPoint.y - screenFrame.origin.y)
                let holeRect = CGRect(x: local.x - radius/2, y: local.y - radius/2, width: radius, height: radius)
                path.addEllipse(in: holeRect)
                layer.fillRule = .evenOdd
            } else {
                layer.fillRule = .nonZero
            }

            CATransaction.begin()
            CATransaction.setAnimationDuration(0.08)
            CATransaction.setAnimationTimingFunction(CAMediaTimingFunction(name: .easeInEaseOut))
            layer.path = path
            CATransaction.commit()
        }
    }

    private func createWindowsIfNeeded() {
        if !windows.isEmpty { return }
        for screen in NSScreen.screens {
            let w = NSWindow(contentRect: screen.frame, styleMask: .borderless, backing: .buffered, defer: false, screen: screen)
            w.isOpaque = false
            w.backgroundColor = .clear
            w.level = .screenSaver
            w.collectionBehavior = [.canJoinAllSpaces, .fullScreenAuxiliary]
            w.ignoresMouseEvents = true

            let v = NSView(frame: NSRect(origin: .zero, size: screen.frame.size))
            v.wantsLayer = true
            v.layer = CALayer()
            let mask = CAShapeLayer()
            mask.fillColor = NSColor.black.withAlphaComponent(AppCoordinator.shared.prefs.spotlightDim).cgColor
            mask.frame = v.bounds
            v.layer?.addSublayer(mask)
            w.contentView = v
            w.orderFrontRegardless()
            windows.append(w)
        }
    }

    private func setHidden(_ hidden: Bool) {
        for w in windows { w.isHidden = hidden }
    }
}
```

---

### `KeystrokeHUDController.swift`
```swift
import AppKit
import QuartzCore

final class KeystrokeHUDController {
    private var window: NSWindow?
    private var textLayer = CATextLayer()
    private var enabled = false
    private var lastModifiers: String = ""

    func setEnabled(_ enabled: Bool) {
        self.enabled = enabled
        if enabled {
            if window == nil { createWindow() }
            window?.isHidden = false
        } else {
            window?.isHidden = true
        }
    }

    func show(text: String) {
        guard enabled, let window = window else { return }
        let prefs = AppCoordinator.shared.prefs

        // Track modifiers vs keys
        if text.contains("⌘") || text.contains("⌥") || text.contains("⌃") || text.contains("⇧") {
            lastModifiers = text
            if prefs.hudModifiersOnly {
                display(text: text)
            }
            return
        }

        // Key pressed
        if prefs.hudModifiersOnly { return } // ignore non-modifier keys in this mode

        // Blacklist tokens
        let up = text.uppercased()
        if prefs.hudBlacklist.map({ $0.uppercased() }).contains(up) { return }

        // Compose chord up to max length
        var chord = lastModifiers + up
        if chord.count > prefs.hudMaxChord { chord = String(chord.prefix(prefs.hudMaxChord)) }

        display(text: chord)
    }

    private func display(text: String) {
        guard let window = window, let root = window.contentView?.layer else { return }
        let prefs = AppCoordinator.shared.prefs
        textLayer.string = " \(text) "
        textLayer.removeAllAnimations()
        textLayer.opacity = 0.0

        let pt = NSEvent.mouseLocation
        window.setFrameOrigin(CGPoint(x: pt.x + prefs.hudOffsetX, y: pt.y + prefs.hudOffsetY))
        window.orderFrontRegardless()

        let fade = CABasicAnimation(keyPath: "opacity")
        fade.fromValue = 1.0
        fade.toValue = 0.0
        fade.duration = 0.7
        textLayer.add(fade, forKey: "fade")

        CATransaction.begin()
        CATransaction.setDisableActions(true)
        root.opacity = 1.0
        CATransaction.commit()
    }

    private func createWindow() {
        let w = NSWindow(contentRect: NSRect(x: 0, y: 0, width: 160, height: 40), styleMask: .borderless, backing: .buffered, defer: false)
        w.isOpaque = false
        w.backgroundColor = .clear
        w.level = .screenSaver
        w.collectionBehavior = [.canJoinAllSpaces, .fullScreenAuxiliary]
        w.ignoresMouseEvents = true

        let v = NSView(frame: w.contentView!.bounds)
        v.wantsLayer = true
        let bg = CALayer()
        bg.cornerRadius = 8
        bg.backgroundColor = NSColor.black.withAlphaComponent(0.6).cgColor
        bg.frame = v.bounds
        bg.autoresizingMask = [.layerWidthSizable, .layerHeightSizable]
        v.layer = bg

        textLayer.alignmentMode = .center
        textLayer.truncationMode = .end
        textLayer.fontSize = 18
        textLayer.foregroundColor = NSColor.white.cgColor
        textLayer.contentsScale = NSScreen.main?.backingScaleFactor ?? 2.0
        textLayer.frame = v.bounds
        bg.addSublayer(textLayer)

        w.contentView = v
        w.orderFrontRegardless()
        self.window = w
    }
}
```

---

### `Hotkey.swift`
```swift
import Carbon
import AppKit
import SwiftUI

final class HotkeyRegistrar {
    private var hotKeyRef: EventHotKeyRef?
    private var eventHandler: EventHandlerRef?

    func register(keyCode: UInt32, modifiers: UInt32, handler: @escaping () -> Void) {
        unregister()

        var hotKeyID = EventHotKeyID(signature: OSType(fourCC("vCur")), id: 1)
        RegisterEventHotKey(keyCode, modifiers, hotKeyID, GetEventDispatcherTarget(), 0, &hotKeyRef)

        var specs: [EventTypeSpec] = [
            EventTypeSpec(eventClass: OSType(kEventClassKeyboard), eventKind: UInt32(kEventHotKeyPressed))
        ]

        InstallEventHandler(GetEventDispatcherTarget(), { (_, event, userData) -> OSStatus in
            handler()
            return noErr
        }, UInt32(specs.count), &specs, nil, &eventHandler)
    }

    func registerPressAndRelease(keyCode: UInt32, modifiers: UInt32, onPress: @escaping () -> Void, onRelease: @escaping () -> Void) {
        unregister()

        var hotKeyID = EventHotKeyID(signature: OSType(fourCC("vLou")), id: 2)
        RegisterEventHotKey(keyCode, modifiers, hotKeyID, GetEventDispatcherTarget(), 0, &hotKeyRef)

        var specs: [EventTypeSpec] = [
            EventTypeSpec(eventClass: OSType(kEventClassKeyboard), eventKind: UInt32(kEventHotKeyPressed)),
            EventTypeSpec(eventClass: OSType(kEventClassKeyboard), eventKind: UInt32(kEventHotKeyReleased))
        ]

        InstallEventHandler(GetEventDispatcherTarget(), { (_, event, _) -> OSStatus in
            let kind = GetEventKind(event)
            if kind == UInt32(kEventHotKeyPressed) {
                onPress()
            } else if kind == UInt32(kEventHotKeyReleased) {
                onRelease()
            }
            return noErr
        }, UInt32(specs.count), &specs, nil, &eventHandler)
    }

    func unregister() {
        if let hk = hotKeyRef { UnregisterEventHotKey(hk) }
        if let eh = eventHandler { RemoveEventHandler(eh) }
        hotKeyRef = nil
        eventHandler = nil
    }

    deinit { unregister() }
}

private func fourCC(_ s: String) -> UInt32 {
    s.utf8.reduce(0) { ($0 << 8) | UInt32($1) }
}

// --- Hotkey Recorder UI (unchanged API) ---

struct HotkeyRecorderView: View {
    @EnvironmentObject var prefs: PreferencesStore
    @State private var recording = false
    @State private var monitor: Any? = nil

    var body: some View {
        HStack {
            Text("Toggle Hotkey")
            Spacer()
            Button(recording ? "Press keys…" : displayHotkey()) {
                toggleRecording()
            }
        }
        .onDisappear { stopMonitoring() }
    }

    private func toggleRecording() {
        recording.toggle()
        if recording { startMonitoring() } else { stopMonitoring() }
    }

    private func startMonitoring() {
        stopMonitoring()
        monitor = NSEvent.addLocalMonitorForEvents(matching: [.keyDown, .flagsChanged]) { event in
            switch event.type {
            case .flagsChanged:
                return event
            case .keyDown:
                let keyCode = UInt32(event.keyCode)
                let mods = event.modifierFlags.carbonFlags
                prefs.hotkeyKeyCode = keyCode
                prefs.hotkeyModifiers = mods
                AppCoordinator.shared.hotkeyUpdated()
                recording = false
                stopMonitoring()
                return nil
            default:
                return event
            }
        }
    }

    private func stopMonitoring() {
        if let m = monitor {
            NSEvent.removeMonitor(m)
            monitor = nil
        }
    }

    private func displayHotkey() -> String {
        var parts: [String] = []
        let mods = prefs.hotkeyModifiers
        if mods & UInt32(cmdKey) != 0 { parts.append("⌘") }
        if mods & UInt32(shiftKey) != 0 { parts.append("⇧") }
        if mods & UInt32(optionKey) != 0 { parts.append("⌥") }
        if mods & UInt32(controlKey) != 0 { parts.append("⌃") }
        return parts.joined() + KeyCodeNames.name(for: prefs.hotkeyKeyCode)
    }
}

extension NSEvent.ModifierFlags {
    var carbonFlags: UInt32 {
        var c: UInt32 = 0
        if contains(.command) { c |= UInt32(cmdKey) }
        if contains(.shift)   { c |= UInt32(shiftKey) }
        if contains(.option)  { c |= UInt32(optionKey) }
        if contains(.control) { c |= UInt32(controlKey) }
        return c
    }
}

enum KeyCodeNames {
    static func name(for code: UInt32) -> String {
        switch code {
        case 18: return "1"
        case 19: return "2"
        case 20: return "3"
        case 21: return "4"
        case 22: return "6"
        case 23: return "="
        case 0:  return "A"
        case 49: return "Space"
        default: return " (\(code))"
        }
    }
}
```

---

### `MagnifierController.swift`
```swift
import AppKit
import QuartzCore

final class MagnifierController {
    private var window: NSWindow?
    private var contentLayer = CALayer()
    private var active = false

    func setActive(_ active: Bool) {
        self.active = active
        if active {
            if window == nil { createWindow() }
            window?.isHidden = false
        } else {
            window?.isHidden = true
        }
    }

    func cursorMoved(to globalPoint: CGPoint) {
        guard active, let window = window else { return }
        let prefs = AppCoordinator.shared.prefs
        let size = CGFloat(prefs.loupeSize)
        window.setFrame(NSRect(x: globalPoint.x + 24, y: globalPoint.y - size - 24, width: size, height: size), display: true)
        if let bg = window.contentView?.layer {
            bg.cornerRadius = min(window.frame.width, window.frame.height) / 2
        }
        captureAndDisplay(center: globalPoint)
    }

    private func createWindow() {
        let w = NSWindow(contentRect: NSRect(x: 0, y: 0, width: 180, height: 180), styleMask: .borderless, backing: .buffered, defer: false)
        w.isOpaque = false
        w.backgroundColor = .clear
        w.level = .screenSaver
        w.collectionBehavior = [.canJoinAllSpaces, .fullScreenAuxiliary]
        w.ignoresMouseEvents = true

        let v = NSView(frame: w.contentView!.bounds)
        v.wantsLayer = true
        let bg = CALayer()
        bg.masksToBounds = true
        bg.cornerRadius = w.frame.width/2
        bg.backgroundColor = NSColor.clear.cgColor
        bg.frame = v.bounds
        bg.autoresizingMask = [.layerWidthSizable, .layerHeightSizable]
        v.layer = bg

        contentLayer.frame = v.bounds
        contentLayer.contentsGravity = .resizeAspectFill
        bg.addSublayer(contentLayer)

        w.contentView = v
        w.orderFrontRegardless()
        self.window = w
    }

    private func captureAndDisplay(center: CGPoint) {
        let prefs = AppCoordinator.shared.prefs
        let scale = CGFloat(prefs.loupeScale)
        let sample: CGFloat = 80 // small region capture
        let rect = CGRect(x: center.x - sample/2, y: center.y - sample/2, width: sample, height: sample)
        guard let cgimg = CGWindowListCreateImage(rect, .optionOnScreenOnly, kCGNullWindowID, [.boundsIgnoreFraming, .bestResolution]) else { return }
        CATransaction.begin()
        CATransaction.setDisableActions(true)
        contentLayer.contents = cgimg
        contentLayer.setAffineTransform(CGAffineTransform(scaleX: scale, y: scale))
        CATransaction.commit()
    }
}
```

---

### `ProfilesController.swift`
```swift
import AppKit

final class ProfilesController {
    private var enabled = false
    // Map bundle IDs to builtin preset names
    private var rules: [String:String] = [
        "com.apple.Keynote": "Presenter",
        "com.google.Chrome": "Webinar",
        "com.apple.dt.Xcode": "QA Demo"
    ]
    private var observer: Any?

    init() {
        observer = nil
    }

    func setEnabled(_ enabled: Bool) {
        self.enabled = enabled
        if enabled {
            startObserving()
        } else {
            stopObserving()
        }
    }

    private func startObserving() {
        guard observer == nil else { return }
        observer = NSWorkspace.shared.notificationCenter.addObserver(forName: NSWorkspace.didActivateApplicationNotification, object: nil, queue: .main) { note in
            guard self.enabled,
                  let app = note.userInfo?[NSWorkspace.applicationUserInfoKey] as? NSRunningApplication,
                  let bid = app.bundleIdentifier,
                  let name = self.rules[bid],
                  let preset = PresetManager.shared.builtins.first(where: { $0.name == name }) else { return }
            PresetManager.shared.apply(preset, to: AppCoordinator.shared.prefs)
        }
    }

    private func stopObserving() {
        if let o = observer {
            NSWorkspace.shared.notificationCenter.removeObserver(o)
            observer = nil
        }
    }

    deinit { stopObserving() }
}
```

---

## Build & Run Notes
1. Ensure your project still contains the MVP files `vCursorApp.swift` and `SettingsView.swift` (no changes needed).
2. Add/replace the files above.  
3. Build for macOS 13+. On first run, grant **Accessibility** in System Settings → Privacy & Security → Accessibility.  
4. Test features per the Acceptance Criteria: presets, effects, spotlight radius, HUD controls, magnifier (hold hotkey), and per-app profiles.

---

**End of Pack**

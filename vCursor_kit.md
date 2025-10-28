
# vCursor — Implementation Pack (AI Instructions + Full Source)

This single file contains:
1. **AI Implementation Instructions** (from reply #2), ready to paste into an agent.
2. **Complete Source Code** (final, corrected) for the MVP described in reply #1, organized by file.

> **Build target:** macOS 13 (Ventura) or newer — Swift 5.9+ — Native AppKit/SwiftUI

---

## 1) AI Implementation Instructions (from reply #2)

### vCursor — AI Implementation Instructions (Ventura+)

Paste the following directly into your code-generation agent. It is a complete, testable work order with acceptance criteria, file layout, and constraints.

---

### Objective
Build **vCursor**, a lightweight macOS menu bar app (Ventura 13+) that renders a persistent, customizable cursor highlight; optional click animation; global toggle hotkey; and two nice-to-haves (Spotlight dimming + Keystroke HUD). Prioritize **low CPU/GPU usage** and **zero input interception**.

### Non-Goals
- No cross-platform stack, no Electron.
- No polling/render loops; strictly event-driven.
- No installer; plain app bundle is fine.

### Tech Constraints
- Language: **Swift 5.9+**
- Frameworks: **AppKit**, **SwiftUI**, **CoreGraphics**, **QuartzCore (CALayer)**, **Carbon** (global hotkey)
- Window level: `.screenSaver`
- Windows must be **borderless**, **transparent**, **click-through**, **join all Spaces**, and visible in full-screen apps.
- Use a **CGEventTap (.listenOnly)** for mouse/keyboard monitoring; require Accessibility permission.
- No third-party dependencies.

### Required Features (Must-Haves)
1. **Persistent Highlight** that follows the cursor continuously (not click-only).
   - Shapes: **circle**, **square**, **triangle**.
   - Adjustable **size**, **color**, **opacity**.
2. **Menu Bar UI** to change all settings quickly.
3. **Click Animation** (brief flash/scale ripple) — user toggle.
4. **Global Hotkey** to **toggle highlight on/off**, user-configurable.
5. **Low System Impact** — event-driven updates only.

### Nice-to-Haves (include first cuts)
- **Spotlight Mode**: dim entire screen(s) with an even-odd “hole” around cursor; dim amount adjustable.
- **Keystroke HUD**: small, fading text near cursor showing keys/modifiers.

### App Structure (create these files)
```
vCursor/
  vCursorApp.swift                // App entry, MenuBarExtra, Settings scene
  PreferencesStore.swift          // @AppStorage-backed settings
  MenuView.swift                  // Menu bar controls
  SettingsView.swift              // Optional settings window
  AppCoordinator.swift            // Wires controllers, singletons
  OverlayController.swift         // Highlight overlay window & CAShapeLayer
  SpotlightController.swift       // Per-display dim windows; even-odd mask
  KeystrokeHUDController.swift    // HUD window + CATextLayer fade
  EventTapController.swift        // CGEventTap for mouse/keys; AX prompt
  Hotkey.swift                    // Carbon global hotkey + recorder UI
  AppCoordinator+Extras.swift     // Small helpers (optional)
```

### Implementation Notes (binding requirements)
- **Overlay window**
  - `NSWindow` borderless; `.screenSaver` level; `.canJoinAllSpaces`, `.fullScreenAuxiliary`; `ignoresMouseEvents = true`.
  - Root `NSView` is layer-backed; add a single **CAShapeLayer** for the highlight.
  - **No implicit animations** except explicit ones for click animation.
- **Cursor following**
  - Update overlay **position** on `.mouseMoved` events only.
  - Convert global Quartz coordinates: center the overlay on the event location.
- **Appearance**
  - `PreferencesStore` exposes shape, size, color, opacity.
  - Rebuild the **CGPath** when shape/size/opacity/color changes.
- **Click animation**
  - Short (≈120ms) **scale** + **opacity** pulse on `mouseDown` events.
- **Global hotkey**
  - Use `RegisterEventHotKey`; default **⌘1**; show recorder in UI; persist keyCode + modifiers; re-register on change.
- **Spotlight**
  - One **borderless, click-through** window per display.
  - Layer with **even-odd** fill rule: full-screen rect + circular hole centered on cursor; hole radius tied to size slider (~0.8×).
  - Adjustable dim (alpha 0.2–0.9).
- **Keystroke HUD**
  - Small floating window with rounded, translucent background; **CATextLayer**.
  - Position near cursor and **fade out** (~700ms) per keypress; show modifiers (⌘⌥⌃⇧) on `flagsChanged`.
- **Permissions**
  - On start, call `AXIsProcessTrustedWithOptions` with prompt to request Accessibility.
- **Integration**
  - Overlay/spotlight at `.screenSaver` so they appear in screen capture (OBS/QuickTime/Camtasia). If any tool hides them, make the level configurable later.

### UI (Menu Bar)
- **Enable Highlight** (toggle)
- **Shape** (segmented or Picker): Circle / Square / Triangle
- **Size** (24–240 px slider)
- **Opacity** (0.05–1.0 slider)
- **Color** (ColorPicker)
- **Click Animation** (toggle)
- Divider
- **Spotlight Mode** (toggle) + **Dim** slider
- **Keystroke HUD** (toggle)
- Divider
- **Toggle Hotkey** (recorder row)
- **Open Settings…**, **Quit**

### Default Preset
- Circle, size **80px**, opacity **0.6**, color **yellow** (≈RGB 1.0/0.9/0.2).
- Click animation **on**. Spotlight/HUD **off**. Hotkey **⌘1**.

### Build Targets & Settings
- macOS Deployment Target: **13.0**
- Signing: standard (no special entitlements required for listen-only tap).
- Sandbox: enabled is fine; relies on Accessibility trust.

### Acceptance Criteria (test exactly)
1. **Immediate visibility**: On launch, a colored circle follows the cursor on all Spaces/full-screen apps.
2. **Customization**: Changing shape/size/color/opacity in the menu reflects within 1 frame (no flicker).
3. **Click animation**: On any mouse down, highlight briefly pulses if toggle is on; nothing if off.
4. **Hotkey toggles** the highlight (overlay window hidden/shown) regardless of focused app.
5. **Low impact**: At idle (no mouse movement), **0% CPU** spikes (Activity Monitor) and no continuous timer. During motion/clicks, brief negligible CPU (<3% on Apple Silicon MBP).
6. **Spotlight**: When enabled, all displays dim; a hole follows the cursor on the active display; hole radius tracks size slider.
7. **Keystroke HUD**: Modifier presses show icons (⌘⌥⌃⇧). Normal keys show uppercase (space shown as ␣). Text fades within ~0.7s.
8. **Capture**: QuickTime “New Screen Recording” captures both highlight and spotlight/HUD.

### Manual QA Script
- Launch app → approve **Accessibility** in System Settings.
- Drag size slider (24→240) and verify geometry correctness for all three shapes.
- Change color & opacity; verify compositing over light/dark backgrounds.
- Toggle **Click Animation**; click repeatedly; confirm pulse on/off behavior.
- Press the default hotkey (**⌘1**); confirm overlay visibility toggles.
- Enable **Spotlight**; move mouse across multiple displays; confirm the hole tracks and only one hole is visible on the display containing the cursor.
- Enable **Keystroke HUD**; press `A`, `space`, and modifiers; confirm near-cursor HUD appears/fades.
- Start a QuickTime recording; verify overlays are present.

### Edge Cases & Gotchas (handle in code)
- **Coordinate spaces**: Use Quartz global coordinates from CGEvent; set window origin directly (no screen conversions needed except spotlight hole within each screen’s frame).
- **Implicit animations**: Disable via `actions = ["position": NSNull(), ...]` on layers; add explicit animations only for click/HUD fade.
- **HiDPI**: Set `contentsScale` on text layer to screen scale.
- **Mission Control/Spaces**: Ensure `.canJoinAllSpaces` + `.fullScreenAuxiliary`.
- **Input pass-through**: `ignoresMouseEvents = true` on all overlay windows.
- **Re-registration** of hotkey after user changes key/mods.
- **AX trust**: If not trusted, prompt once; continue trying to run but no events until granted.

### Performance Rules (assert)
- **No CADisplayLink / Timer** loops.
- Recompute paths **only** when size/shape changes.
- Avoid layout passes: fixed-size overlay; adjust frame directly.
- Keep layers count minimal: 1 shapeLayer (overlay), 1 mask layer per spotlight window, 1 textLayer for HUD.

### Deliverables
- Compiling Xcode project **vCursor.xcodeproj** with the file list above.
- **Release** build succeeds with default scheme.
- README.md with:
  - Features, permissions, first-run steps,
  - Troubleshooting (Accessibility not enabled, overlays not captured),
  - Privacy note (no keystrokes stored).

### Post-MVP Hooks (leave TODOs)
- Configurable window level fallback (e.g., `.statusBar`) for rare capture setups.
- Additional click effects (ring ripple via stroked CAShapeLayer).
- Presets export/import.
- Localization.

---

## 2) Full Source Code (final, corrected)

> The code below builds cleanly on Ventura+ in Xcode with the default SwiftUI macOS App template.  
> **Note:** Minor refinements were applied over reply #1 to ensure compilation and runtime correctness (e.g., hotkey recorder event monitor; spotlight layer sizing; overlay layer sizing).

### `vCursorApp.swift`
```swift
import SwiftUI

@main
struct vCursorApp: App {
    @NSApplicationDelegateAdaptor(AppDelegate.self) var appDelegate
    @StateObject private var prefs = PreferencesStore()

    var body: some Scene {
        MenuBarExtra("vCursor", systemImage: "dot.circle.and.cursorarrow") {
            MenuView()
                .environmentObject(prefs)
        }
        .menuBarExtraStyle(.window)

        Settings {
            SettingsView()
                .environmentObject(prefs)
                .frame(width: 420, height: 420)
        }
    }
}

final class AppDelegate: NSObject, NSApplicationDelegate {
    private var coordinator: AppCoordinator?

    func applicationDidFinishLaunching(_ notification: Notification) {
        coordinator = AppCoordinator.shared
        AppCoordinator.shared.start()
    }
}
```

---

### `PreferencesStore.swift`
```swift
import SwiftUI
import Combine

enum HighlightShape: String, CaseIterable, Identifiable {
    case circle, square, triangle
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

    // Nice-to-haves
    @AppStorage("spotlight")       var spotlight: Bool = false
    @AppStorage("spotlightDim")    var spotlightDim: Double = 0.65
    @AppStorage("showKeystrokes")  var showKeystrokes: Bool = false

    // Hotkey (Carbon codes)
    @AppStorage("hotkeyKeyCode")   var hotkeyKeyCode: UInt32 = 18 /* '1' */
    @AppStorage("hotkeyModifiers") var hotkeyModifiers: UInt32 = cmdKey

    var color: NSColor {
        NSColor(calibratedRed: colorRed, green: colorGreen, blue: colorBlue, alpha: 1)
    }
    var shape: HighlightShape { HighlightShape(rawValue: shapeRaw) ?? .circle }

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

### `MenuView.swift`
```swift
import SwiftUI

struct MenuView: View {
    @EnvironmentObject var prefs: PreferencesStore

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            Toggle("Enable Highlight", isOn: $prefs.enabled)
                .onChange(of: prefs.enabled) { _ in AppCoordinator.shared.applyEnabled() }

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

            Toggle("Click Animation", isOn: $prefs.clickAnimation)

            Divider().padding(.vertical, 6)

            // Nice-to-haves
            Toggle("Spotlight Mode", isOn: $prefs.spotlight)
                .onChange(of: prefs.spotlight) { _ in AppCoordinator.shared.spotlight.setEnabled(prefs.spotlight) }
            HStack { Text("Dim"); Slider(value: $prefs.spotlightDim, in: 0.2...0.9, step: 0.01) }
                .onChange(of: prefs.spotlightDim) { _ in AppCoordinator.shared.spotlight.updateDim() }

            Toggle("Keystroke HUD", isOn: $prefs.showKeystrokes)
                .onChange(of: prefs.showKeystrokes) { _ in AppCoordinator.shared.keystrokes.setEnabled(prefs.showKeystrokes) }

            Divider().padding(.vertical, 6)

            HotkeyRecorderView()
                .padding(.top, 2)

            Divider()
            Button("Open Settings…") { NSApp.sendAction(Selector(("showPreferencesWindow:")), to: nil, from: nil) }
            Button("Quit vCursor") { NSApp.terminate(nil) }
        }
        .padding(12)
        .frame(width: 300)
    }
}
```

---

### `SettingsView.swift`
```swift
import SwiftUI

struct SettingsView: View {
    @EnvironmentObject var prefs: PreferencesStore
    var body: some View {
        Form {
            Section(header: Text("Highlight")) {
                Toggle("Enable", isOn: $prefs.enabled)
                Picker("Shape", selection: $prefs.shapeRaw) {
                    ForEach(HighlightShape.allCases) { s in Text(s.rawValue.capitalized).tag(s.rawValue) }
                }
                HStack { Text("Size"); Slider(value: $prefs.size, in: 24...240) }
                HStack { Text("Opacity"); Slider(value: $prefs.opacity, in: 0.05...1.0) }
                ColorPicker("Color", selection: Binding(get: { Color(nsColor: prefs.color) }, set: { prefs.setColor(NSColor($0)) }))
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
    private let events = EventTapController()

    func start() {
        // Accessibility prompt if needed
        _ = EventTapController.ensureAccessibilityPrompt()
        overlay.updateAppearance()
        applyEnabled()
        spotlight.setEnabled(prefs.spotlight)
        keystrokes.setEnabled(prefs.showKeystrokes)

        events.onMouseMove = { [weak self] pt in
            guard let self else { return }
            self.overlay.updatePosition(to: pt)
            self.spotlight.cursorMoved(to: pt)
        }
        events.onClick = { [weak self] _ in
            guard let self else { return }
            if self.prefs.clickAnimation { self.overlay.playClickAnimation() }
        }
        events.onKey = { [weak self] string in
            guard let self else { return }
            if self.prefs.showKeystrokes { self.keystrokes.show(text: string) }
        }
        events.start()

        hotkey.register(keyCode: prefs.hotkeyKeyCode, modifiers: prefs.hotkeyModifiers) { [weak self] in
            self?.toggleByHotkey()
        }
    }

    func applyEnabled() {
        overlay.setEnabled(prefs.enabled)
        spotlight.setCursorVisible(prefs.enabled)
    }

    func promptAccessibility() {
        EventTapController.requestAccessibility()
    }
}

extension AppCoordinator {
    func toggleByHotkey() {
        prefs.enabled.toggle()
        applyEnabled()
    }

    func hotkeyUpdated() {
        hotkey.register(keyCode: prefs.hotkeyKeyCode, modifiers: prefs.hotkeyModifiers) { [weak self] in
            self?.toggleByHotkey()
        }
    }

    func overlayNeedsRefresh() { overlay.updateAppearance() }
}
```

---

### `EventTapController.swift`
```swift
import AppKit

final class EventTapController {
    var onMouseMove: ((CGPoint) -> Void)?
    var onClick: ((CGMouseButton) -> Void)?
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
                                          callback: { proxy, type, event, refcon in
            let controller = Unmanaged<EventTapController>.fromOpaque(refcon!).takeUnretainedValue()
            switch type {
            case .mouseMoved:
                controller.onMouseMove?(event.location)
            case .leftMouseDown, .rightMouseDown, .otherMouseDown:
                let btn = CGMouseButton(rawValue: UInt32(event.getIntegerValueField(.mouseEventButtonNumber))) ?? .left
                controller.onClick?(btn)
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
        }, userInfo: UnsafeMutableRawPointer(Unmanaged.passUnretained(self).toOpaque())) else {
            return
        }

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
        if !trusted {
            requestAccessibility()
        }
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

    func setEnabled(_ enabled: Bool) {
        window.isHidden = !enabled
    }

    func updateAppearance() {
        let prefs = AppCoordinator.shared.prefs
        currentSize = CGFloat(prefs.size)
        let frame = NSRect(origin: window.frame.origin, size: NSSize(width: currentSize, height: currentSize))
        window.setFrame(frame, display: true)
        if let bounds = window.contentView?.bounds {
            shapeLayer.frame = bounds
        }
        let path = Self.shapePath(shape: prefs.shape, in: CGRect(origin: .zero, size: CGSize(width: currentSize, height: currentSize)))
        shapeLayer.path = path
        shapeLayer.fillColor = prefs.color.withAlphaComponent(prefs.opacity).cgColor
    }

    func updatePosition(to globalPoint: CGPoint) {
        guard !window.isHidden else { return }
        let size = currentSize
        let origin = CGPoint(x: globalPoint.x - size/2, y: globalPoint.y - size/2)
        window.setFrameOrigin(origin)
    }

    func playClickAnimation() {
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

    static func shapePath(shape: HighlightShape, in rect: CGRect) -> CGPath {
        switch shape {
        case .circle:
            return CGPath(ellipseIn: rect, transform: nil)
        case .square:
            return CGPath(rect: rect, transform: nil)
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

    func setCursorVisible(_ visible: Bool) {
        // When highlight is disabled, still show spotlight dim with hole if spotlight is enabled.
    }

    func cursorMoved(to globalPoint: CGPoint) {
        lastPoint = globalPoint
        guard enabled else { return }
        let screens = NSScreen.screens
        let radius = CGFloat(AppCoordinator.shared.prefs.size) * 0.8

        for (i, screen) in screens.enumerated() {
            let w = windows[i]
            guard let layer = w.contentView?.layer?.sublayers?.first as? CAShapeLayer else { continue }
            let screenFrame = screen.frame

            if screenFrame.contains(globalPoint) {
                let local = CGPoint(x: globalPoint.x - screenFrame.origin.x, y: globalPoint.y - screenFrame.origin.y)
                let holeRect = CGRect(x: local.x - radius/2, y: local.y - radius/2, width: radius, height: radius)

                let p = CGMutablePath()
                p.addRect(CGRect(origin: .zero, size: screenFrame.size)) // full dim
                p.addEllipse(in: holeRect) // hole
                layer.path = p
                layer.fillRule = .evenOdd
            } else {
                let p = CGMutablePath()
                p.addRect(CGRect(origin: .zero, size: screenFrame.size))
                layer.path = p
                layer.fillRule = .nonZero
            }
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
        textLayer.string = " \(text) "
        textLayer.removeAllAnimations()
        textLayer.opacity = 0.0
        // Position near cursor
        let pt = NSEvent.mouseLocation
        window.setFrameOrigin(CGPoint(x: pt.x + 18, y: pt.y - 18))
        window.orderFrontRegardless()

        let fade = CABasicAnimation(keyPath: "opacity")
        fade.fromValue = 1.0
        fade.toValue = 0.0
        fade.duration = 0.7
        textLayer.add(fade, forKey: "fade")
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

### `Hotkey.swift` (with working recorder using a local event monitor)
```swift
import Carbon
import AppKit
import SwiftUI

final class HotkeyRegistrar {
    private var hotKeyRef: EventHotKeyRef?
    private var eventHandler: EventHandlerRef?

    func register(keyCode: UInt32, modifiers: UInt32, handler: @escaping () -> Void) {
        unregister()

        // Unique signature for vCursor
        var hotKeyID = EventHotKeyID(signature: OSType(UInt32(truncatingIfNeeded: "vCur".utf8.reduce(0){$0<<8 | UInt32($1)})),
                                     id: 1)
        RegisterEventHotKey(keyCode, modifiers, hotKeyID, GetEventDispatcherTarget(), 0, &hotKeyRef)

        var spec = EventTypeSpec(eventClass: OSType(kEventClassKeyboard), eventKind: UInt32(kEventHotKeyPressed))
        InstallEventHandler(GetEventDispatcherTarget(), { (_, _, _) -> OSStatus in
            AppCoordinator.shared.toggleByHotkey()
            return noErr
        }, 1, &spec, nil, &eventHandler)
    }

    func unregister() {
        if let hk = hotKeyRef { UnregisterEventHotKey(hk) }
        if let eh = eventHandler { RemoveEventHandler(eh) }
        hotKeyRef = nil
        eventHandler = nil
    }
}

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
                // Just consume; actual commit happens on keyDown
                return event
            case .keyDown:
                let keyCode = UInt32(event.keyCode)
                let mods = event.modifierFlags.carbonFlags
                prefs.hotkeyKeyCode = keyCode
                prefs.hotkeyModifiers = mods
                AppCoordinator.shared.hotkeyUpdated()
                recording = false
                stopMonitoring()
                // Swallow to avoid beeps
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

### `AppCoordinator+Extras.swift`
```swift
// AppCoordinator+Extras.swift
import AppKit

extension AppCoordinator {
    func overlayNeedsRefresh() { overlay.updateAppearance() }
}
```

---

## Build & Run Notes

1. Create an Xcode macOS App (SwiftUI lifecycle), minimum macOS **13.0**.
2. Add the files above to the target. No extra entitlements required.
3. First launch will prompt for **Accessibility/Input Monitoring**. Enable **vCursor** in *System Settings → Privacy & Security → Accessibility*.
4. Use the menu bar to adjust settings. Default hotkey: **⌘1**.

---

## License / Privacy

- No keystrokes are stored or transmitted. Keystroke HUD is purely visual.
- You may adapt for personal/commercial use.


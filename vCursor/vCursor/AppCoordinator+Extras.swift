// AppCoordinator+Extras.swift
import AppKit
import QuartzCore

extension AppCoordinator {
    func overlayNeedsRefresh() { overlay.updateAppearance() }
}

// MARK: - Presets
struct VCColor: Codable, Equatable { let r: Double; let g: Double; let b: Double }

struct VCPreset: Codable, Identifiable, Equatable {
    var id: String { name }
    let name: String
    let shape: String
    let size: Double
    let opacity: Double
    let color: VCColor
    let clickEffectStyle: String
    let clickAnimation: Bool
    let spotlightDim: Double
    let spotlightRadius: Double
}

final class PresetManager {
    static let shared = PresetManager()

    private(set) var builtins: [VCPreset] = [
        .init(name: "Presenter", shape: "circle", size: 80, opacity: 0.6, color: VCColor(r: 1.0, g: 0.9, b: 0.2), clickEffectStyle: "pulseAndRipple", clickAnimation: true, spotlightDim: 0.65, spotlightRadius: 180),
        .init(name: "Low-Contrast UI", shape: "circle", size: 88, opacity: 0.7, color: VCColor(r: 1.0, g: 0.75, b: 0.0), clickEffectStyle: "ripple", clickAnimation: true, spotlightDim: 0.5, spotlightRadius: 220),
        .init(name: "Dark Stage", shape: "square", size: 76, opacity: 0.5, color: VCColor(r: 0.9, g: 0.2, b: 0.2), clickEffectStyle: "pulse", clickAnimation: true, spotlightDim: 0.75, spotlightRadius: 240),
        .init(name: "Webinar", shape: "triangle", size: 84, opacity: 0.6, color: VCColor(r: 0.2, g: 0.8, b: 1.0), clickEffectStyle: "pulseAndRipple", clickAnimation: true, spotlightDim: 0.6, spotlightRadius: 200),
        .init(name: "QA Demo", shape: "square", size: 70, opacity: 0.7, color: VCColor(r: 0.3, g: 1.0, b: 0.3), clickEffectStyle: "ripple", clickAnimation: true, spotlightDim: 0.55, spotlightRadius: 180),
        .init(name: "High-Contrast Access", shape: "circle", size: 96, opacity: 0.85, color: VCColor(r: 1.0, g: 1.0, b: 0.0), clickEffectStyle: "pulse", clickAnimation: true, spotlightDim: 0.65, spotlightRadius: 260)
    ]

    @MainActor func apply(_ preset: VCPreset, to prefs: PreferencesStore) {
        prefs.shapeRaw = preset.shape
        prefs.size = preset.size
        prefs.opacity = preset.opacity
        prefs.colorRed = preset.color.r
        prefs.colorGreen = preset.color.g
        prefs.colorBlue = preset.color.b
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
            color: VCColor(r: prefs.colorRed, g: prefs.colorGreen, b: prefs.colorBlue),
            clickEffectStyle: prefs.clickEffectStyleRaw,
            clickAnimation: prefs.clickAnimation,
            spotlightDim: prefs.spotlightDim,
            spotlightRadius: prefs.spotlightRadius
        )
        let data = try JSONEncoder().encode(p)
        try data.write(to: url)
    }

    @MainActor func importPreset(from url: URL, to prefs: PreferencesStore) throws {
        let data = try Data(contentsOf: url)
        let p = try JSONDecoder().decode(VCPreset.self, from: data)
        apply(p, to: prefs)
    }
}

// MARK: - Profiles (per-app presets)
@MainActor
final class ProfilesController {
    private var enabled = false
    // Map bundle IDs to builtin preset names
    private var rules: [String:String] = [
        "com.apple.Keynote": "Presenter",
        "com.google.Chrome": "Webinar",
        "com.apple.dt.Xcode": "QA Demo"
    ]
    private var observer: Any?

    init() { observer = nil }

    func setEnabled(_ enabled: Bool) {
        self.enabled = enabled
        if enabled { startObserving() } else { stopObserving() }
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

    deinit {
        if let o = observer {
            NSWorkspace.shared.notificationCenter.removeObserver(o)
            observer = nil
        }
    }
}

// MARK: - Magnifier (hold-to-show)
@MainActor
final class MagnifierController {
    private var window: NSWindow?
    private let contentLayer = CALayer()
    private var active = false

    func setActive(_ active: Bool) {
        self.active = active
        if active {
            if window == nil { createWindow() }
            window?.setIsVisible(true)
        } else {
            window?.setIsVisible(false)
        }
    }

    func cursorMoved(to globalPoint: CGPoint) {
        guard active, let window = window else { return }
        let prefs = AppCoordinator.shared.prefs
        let size = CGFloat(prefs.loupeSize)

        let cocoa = Self.toCocoaPoint(fromQuartz: globalPoint)
        window.setFrame(NSRect(x: cocoa.x + 24, y: cocoa.y - size - 24, width: size, height: size), display: true)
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
        let sample: CGFloat = 80
        let rect = CGRect(x: center.x - sample/2, y: center.y - sample/2, width: sample, height: sample)
        guard let cgimg = CGWindowListCreateImage(rect, .optionOnScreenOnly, kCGNullWindowID, [.boundsIgnoreFraming, .bestResolution]) else { return }
        CATransaction.begin()
        CATransaction.setDisableActions(true)
        contentLayer.contents = cgimg
        contentLayer.setAffineTransform(CGAffineTransform(scaleX: scale, y: scale))
        CATransaction.commit()
    }

    private static func toCocoaPoint(fromQuartz pt: CGPoint) -> CGPoint {
        // Convert using the MAIN screen's maxY; if main is nil, fall back to
        // the screen at origin (0,0) or the first available.
        let primary = NSScreen.screens.first(where: { $0.frame.origin.equalTo(.zero) }) ?? NSScreen.main ?? NSScreen.screens.first
        let maxY = primary?.frame.maxY ?? 0
        let converted = CGPoint(x: pt.x, y: maxY - pt.y)
        return converted
    }

    deinit {
        // Simple cleanup
        contentLayer.removeAllAnimations()
        contentLayer.removeFromSuperlayer()
        window = nil
    }
}

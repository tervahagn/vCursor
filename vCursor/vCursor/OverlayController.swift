import AppKit
import QuartzCore

@MainActor
final class OverlayController {
    private let window: NSWindow
    private let shapeLayer = CAShapeLayer()
    private var currentSize: CGFloat = 80
    private var lastUpdatePoint: CGPoint = .zero
    private let minimumMoveDistance: CGFloat = 1.0
    private var positionTimer: Timer?

    init() {
        print("📺 OVERLAY: Initializing OverlayController...")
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
        print("📺 OVERLAY: Window created with frame: \(window.frame)")
        print("📺 OVERLAY: Window level: \(window.level.rawValue)")
        print("📺 OVERLAY: Window ignores mouse events: \(window.ignoresMouseEvents)")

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
        print("📺 OVERLAY: Window ordered front regardless")
        print("📺 OVERLAY: Initial window visibility: \(window.isVisible)")
        print("✅ OVERLAY: OverlayController initialization complete")

        // Start lightweight polling as a safety net so the overlay follows the
        // mouse even if event taps are unavailable (no permissions, etc.).
        startPositionPolling()
    }

    deinit {
        // Simple cleanup without async/await
        shapeLayer.removeFromSuperlayer()
        shapeLayer.removeAllAnimations()
    }

    func setEnabled(_ enabled: Bool) {
        print("📺 OVERLAY: setEnabled called with: \(enabled)")
        print("📺 OVERLAY: Window current visibility: \(window.isVisible)")
        window.setIsVisible(enabled)
        print("📺 OVERLAY: Window new visibility: \(window.isVisible)")
        print("✅ OVERLAY: setEnabled completed")
    }

    func updateAppearance() {
        print("🎨 OVERLAY: updateAppearance called")
        let prefs = AppCoordinator.shared.prefs
        currentSize = CGFloat(prefs.size)
        print("🎨 OVERLAY: New size: \(currentSize)")

        let frame = NSRect(origin: window.frame.origin, size: NSSize(width: currentSize, height: currentSize))
        print("🎨 OVERLAY: Setting frame to: \(frame)")
        window.setFrame(frame, display: true)

        if let bounds = window.contentView?.bounds {
            shapeLayer.frame = bounds
            print("🎨 OVERLAY: Shape layer frame set to: \(bounds)")
        }

        let path = Self.shapePath(shape: prefs.shape, in: CGRect(origin: .zero, size: CGSize(width: currentSize, height: currentSize)))
        print("🎨 OVERLAY: Created path for shape: \(prefs.shape)")

        CATransaction.begin()
        CATransaction.setDisableActions(true)
        shapeLayer.path = path
        shapeLayer.fillColor = prefs.color.withAlphaComponent(prefs.opacity).cgColor
        print("🎨 OVERLAY: Set fill color with opacity: \(prefs.opacity)")
        CATransaction.commit()
        shapeLayer.setNeedsDisplay()
        window.contentView?.needsDisplay = true
        print("✅ OVERLAY: updateAppearance completed")
    }

    func updatePosition(to globalPoint: CGPoint) {
        print("📍 OVERLAY: updatePosition called with globalPoint: \(globalPoint)")
        NSLog("🚨 VCURSOR OVERLAY: updatePosition called (%.1f,%.1f)", globalPoint.x, globalPoint.y)
        print("📍 OVERLAY: Window isVisible: \(window.isVisible)")

        guard window.isVisible else {
            print("❌ OVERLAY: Window not visible, skipping position update")
            return
        }

        // Throttle updates to reduce performance impact during rapid mouse movements
        let distance = sqrt(pow(globalPoint.x - lastUpdatePoint.x, 2) + pow(globalPoint.y - lastUpdatePoint.y, 2))
        print("📍 OVERLAY: Distance from last point: \(distance) (minimum: \(minimumMoveDistance))")

        guard distance >= minimumMoveDistance else {
            print("⏸️ OVERLAY: Distance too small, throttling update")
            return
        }

        lastUpdatePoint = globalPoint
        let size = currentSize
        print("📍 OVERLAY: Processing position update - size: \(size)")

        // Convert from Quartz (origin top-left of MAIN display) to Cocoa
        // (origin bottom-left of MAIN display). CGEvent locations are based on
        // the main screen’s origin; if NSScreen.main is nil (menu bar app),
        // fall back to the screen at origin (0,0) or the first screen.
        let primary = NSScreen.screens.first(where: { $0.frame.origin.equalTo(.zero) }) ?? NSScreen.main ?? NSScreen.screens.first
        let mainMaxY = primary?.frame.maxY ?? 0
        let cocoaPoint = CGPoint(x: globalPoint.x, y: mainMaxY - globalPoint.y)
        print("📍 OVERLAY: Computed mainMaxY: \(mainMaxY), cocoaPoint: \(cocoaPoint)")

        // Find the target screen using Cocoa coords (same space as screen.frames)
        let targetScreen = NSScreen.screens.first { $0.frame.contains(cocoaPoint) } ?? NSScreen.main
        if let targetScreen {
            print("✅ OVERLAY: Target screen frame: \(targetScreen.frame)")
        } else {
            print("⚠️ OVERLAY: No target screen found, proceeding without screen context")
        }

        let origin = CGPoint(x: cocoaPoint.x - size/2, y: cocoaPoint.y - size/2)
        print("✅ OVERLAY: Setting window origin to: \(origin)")
        NSLog("🚨 VCURSOR OVERLAY: Setting window origin (%.1f,%.1f)", origin.x, origin.y)
        let oldFrame = window.frame
        window.setFrameOrigin(origin)
        let newFrame = window.frame
        print("✅ OVERLAY: Window frame updated from \(oldFrame) to \(newFrame)")
    }

    // MARK: - Fallback mouse polling (no permissions needed)

    private func startPositionPolling() {
        stopPositionPolling()
        positionTimer = Timer.scheduledTimer(timeInterval: 1.0/60.0, target: self, selector: #selector(pollMouse), userInfo: nil, repeats: true)
        RunLoop.main.add(positionTimer!, forMode: .common)
        print("🕒 OVERLAY: Started position polling timer")
    }

    private func stopPositionPolling() {
        positionTimer?.invalidate()
        positionTimer = nil
    }

    @objc private func pollMouse() {
        guard window.isVisible else { return }
        let cocoaPoint = NSEvent.mouseLocation
        let origin = CGPoint(x: cocoaPoint.x - currentSize/2, y: cocoaPoint.y - currentSize/2)
        window.setFrameOrigin(origin)
    }

    func playClickAnimation(button: CGMouseButton, clickCount: Int) {

        let prefs = AppCoordinator.shared.prefs
        let style = resolvedStyle(for: button, base: prefs.clickEffectStyle)

        if style == .pulse || style == .pulseAndRipple {
            pulse()
        }
        if style == .ripple || style == .pulseAndRipple {
            ripple()
        }

        if prefs.effectDoubleBurst && clickCount > 1 {
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.08) { [weak self] in
                guard let self else { return }
                if style == .pulse || style == .pulseAndRipple { self.pulse() }
                if style == .ripple || style == .pulseAndRipple { self.ripple() }
            }
        }
    }

    private func resolvedStyle(for button: CGMouseButton, base: ClickEffectStyle) -> ClickEffectStyle {
        let prefs = AppCoordinator.shared.prefs
        guard prefs.effectLeftRightVariant, button == .right else { return base }
        switch base {
        case .pulse: return .ripple
        case .ripple: return .pulse
        case .pulseAndRipple: return .pulseAndRipple
        }
    }

    private func pulse() {
        shapeLayer.removeAnimation(forKey: "pulseScale")
        shapeLayer.removeAnimation(forKey: "pulseFlash")

        let scale = CABasicAnimation(keyPath: "transform.scale")
        scale.fromValue = 1.0
        scale.toValue = 1.2
        scale.duration = 0.12
        scale.autoreverses = true
        scale.timingFunction = CAMediaTimingFunction(name: .easeInEaseOut)
        scale.isRemovedOnCompletion = true

        let flash = CABasicAnimation(keyPath: "opacity")
        flash.fromValue = shapeLayer.opacity
        flash.toValue = min(1.0, shapeLayer.opacity + 0.25)
        flash.duration = 0.12
        flash.autoreverses = true
        flash.timingFunction = CAMediaTimingFunction(name: .easeInEaseOut)
        flash.isRemovedOnCompletion = true

        shapeLayer.add(scale, forKey: "pulseScale")
        shapeLayer.add(flash, forKey: "pulseFlash")
    }

    private func ripple() {
        guard let parent = shapeLayer.superlayer else { return }
        let ripple = CAShapeLayer()
        ripple.frame = shapeLayer.frame
        ripple.path = shapeLayer.path
        ripple.fillColor = NSColor.clear.cgColor
        ripple.strokeColor = (AppCoordinator.shared.prefs.color.withAlphaComponent(0.9)).cgColor
        ripple.lineWidth = 3.0
        parent.addSublayer(ripple)

        let group = CAAnimationGroup()
        group.duration = 0.35
        group.timingFunction = CAMediaTimingFunction(name: .easeOut)

        let scale = CABasicAnimation(keyPath: "transform.scale")
        scale.fromValue = 1.0
        scale.toValue = 1.7

        let fade = CABasicAnimation(keyPath: "opacity")
        fade.fromValue = 1.0
        fade.toValue = 0.0

        group.animations = [scale, fade]
        CATransaction.begin()
        CATransaction.setCompletionBlock { ripple.removeFromSuperlayer() }
        ripple.add(group, forKey: "ripple")
        CATransaction.commit()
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

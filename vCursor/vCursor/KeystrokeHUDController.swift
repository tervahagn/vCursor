import AppKit
import QuartzCore

@MainActor
final class KeystrokeHUDController {
    private var window: NSWindow?
    private var textLayer = CATextLayer()
    private var enabled = false
    private var lastModifiers: String = ""

    func setEnabled(_ enabled: Bool) {
        self.enabled = enabled
        if enabled {
            if window == nil { createWindow() }
            window?.setIsVisible(true)
        } else {
            window?.setIsVisible(false)
        }
    }

    func show(text: String) {
        guard enabled else { return }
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
        if prefs.hudModifiersOnly { return }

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

    deinit {
        // Simple cleanup
        textLayer.removeAllAnimations()
        textLayer.removeFromSuperlayer()
        window = nil
    }
}

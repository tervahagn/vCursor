import AppKit
import QuartzCore

@MainActor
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
        let screens = NSScreen.screens
        let radius = CGFloat(AppCoordinator.shared.prefs.spotlightRadius)
        let primary = screens.first(where: { $0.frame.origin.equalTo(.zero) }) ?? NSScreen.main ?? screens.first
        let mainMaxY = primary?.frame.maxY ?? 0

        for (i, screen) in screens.enumerated() {
            let w = windows[i]
            guard let layer = w.contentView?.layer?.sublayers?.first as? CAShapeLayer else { continue }
            let screenFrame = screen.frame
            // Convert Quartz to Cocoa using MAIN screen maxY
            let convertedGlobalPoint = CGPoint(x: globalPoint.x, y: mainMaxY - globalPoint.y)

            if screenFrame.contains(convertedGlobalPoint) {
                let local = CGPoint(x: convertedGlobalPoint.x - screenFrame.origin.x,
                                    y: convertedGlobalPoint.y - screenFrame.origin.y)
                let holeRect = CGRect(x: local.x - radius/2, y: local.y - radius/2, width: radius, height: radius)

                let p = CGMutablePath()
                p.addRect(CGRect(origin: .zero, size: screenFrame.size)) // full dim

                // Use the same shape as the main cursor highlight
                let shape = AppCoordinator.shared.prefs.shape
                switch shape {
                case .circle:
                    p.addEllipse(in: holeRect)
                case .square:
                    p.addRect(holeRect)
                case .triangle:
                    let trianglePath = CGMutablePath()
                    trianglePath.move(to: CGPoint(x: holeRect.midX, y: holeRect.maxY))
                    trianglePath.addLine(to: CGPoint(x: holeRect.minX, y: holeRect.minY))
                    trianglePath.addLine(to: CGPoint(x: holeRect.maxX, y: holeRect.minY))
                    trianglePath.closeSubpath()
                    p.addPath(trianglePath)
                }

                CATransaction.begin()
                CATransaction.setAnimationDuration(0.08)
                CATransaction.setAnimationTimingFunction(CAMediaTimingFunction(name: .easeInEaseOut))
                layer.path = p
                layer.fillRule = .evenOdd
                CATransaction.commit()
            } else {
                let p = CGMutablePath()
                p.addRect(CGRect(origin: .zero, size: screenFrame.size))
                CATransaction.begin()
                CATransaction.setAnimationDuration(0.08)
                CATransaction.setAnimationTimingFunction(CAMediaTimingFunction(name: .easeInEaseOut))
                layer.path = p
                layer.fillRule = .nonZero
                CATransaction.commit()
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

    deinit {
        // Simple cleanup
        windows.removeAll()
    }

    private func setHidden(_ hidden: Bool) {
        for w in windows { w.setIsVisible(!hidden) }
    }
}

import AppKit

@MainActor
final class AppCoordinator: ObservableObject {
    static let shared = AppCoordinator()

    let prefs = PreferencesStore.shared
    let overlay = OverlayController()
    let spotlight = SpotlightController()
    let keystrokes = KeystrokeHUDController()
    let hotkey = HotkeyRegistrar()
    let loupeHotkey = HotkeyRegistrar()
    let profiles = ProfilesController()
    let magnifier = MagnifierController()
    private let events = EventTapController()

    /// Published property to track event monitoring errors for UI feedback
    @Published var lastEventError: EventTapError?

    func start() async {
        print("🚀 APPCOORDINATOR: Starting app coordinator...")

        // CRITICAL DEBUG: Create test file to verify coordinator starts
        do {
            let testData = "AppCoordinator.start() called at \(Date())\n"
            try testData.write(to: URL(fileURLWithPath: "/tmp/vcursor_coordinator.log"), atomically: true, encoding: .utf8)
        } catch {
            NSLog("Failed to write coordinator log: \(error)")
        }

        // Ensure app can run in background
        NSApp.setActivationPolicy(.accessory)
        print("🚀 APPCOORDINATOR: Set activation policy to accessory")

        // Accessibility prompt if needed
        let hasAccessibility = EventTapController.ensureAccessibilityPrompt()
        print("🔐 APPCOORDINATOR: Accessibility check result: \(hasAccessibility)")

        overlay.updateAppearance()
        applyEnabled()
        spotlight.applyParameters()
        spotlight.setEnabled(prefs.spotlight)
        keystrokes.setEnabled(prefs.showKeystrokes)
        profiles.setEnabled(prefs.profilesEnabled)
        print("🚀 APPCOORDINATOR: UI components initialized")

        // Configure event callbacks
        print("🔗 APPCOORDINATOR: Setting up event callbacks...")

        events.onMouseMove = { [weak self] pt in
            print("🖱️ APPCOORDINATOR: onMouseMove called with point: \(pt)")
            NSLog("🚨 VCURSOR APPCOORDINATOR: onMouseMove (%.1f,%.1f)", pt.x, pt.y)
            guard let self else {
                print("❌ APPCOORDINATOR: self is nil in onMouseMove")
                return
            }
            print("🖱️ APPCOORDINATOR: Calling overlay.updatePosition(to: \(pt))")
            NSLog("🚨 VCURSOR APPCOORDINATOR: Calling overlay.updatePosition (%.1f,%.1f)", pt.x, pt.y)
            self.overlay.updatePosition(to: pt)
            print("🖱️ APPCOORDINATOR: Calling spotlight.cursorMoved(to: \(pt))")
            self.spotlight.cursorMoved(to: pt)
            print("🖱️ APPCOORDINATOR: Calling magnifier.cursorMoved(to: \(pt))")
            self.magnifier.cursorMoved(to: pt)
            print("✅ APPCOORDINATOR: onMouseMove completed")
        }
        print("✅ APPCOORDINATOR: onMouseMove callback set")

        events.onClick = { [weak self] btn, count in
            print("🖱️ APPCOORDINATOR: onClick called - button: \(btn), count: \(count)")
            guard let self else {
                print("❌ APPCOORDINATOR: self is nil in onClick")
                return
            }
            if self.prefs.clickAnimation {
                print("🖱️ APPCOORDINATOR: Playing click animation")
                self.overlay.playClickAnimation(button: btn, clickCount: count)
            } else {
                print("🖱️ APPCOORDINATOR: Click animation disabled")
            }
        }
        print("✅ APPCOORDINATOR: onClick callback set")

        events.onKey = { [weak self] string in
            print("⌨️ APPCOORDINATOR: onKey called with: \(string)")
            guard let self else {
                print("❌ APPCOORDINATOR: self is nil in onKey")
                return
            }
            if self.prefs.showKeystrokes {
                self.keystrokes.show(text: string)
            }
        }
        print("✅ APPCOORDINATOR: onKey callback set")

        // Configure error handling
        events.onError = { [weak self] error in
            print("❌ APPCOORDINATOR: Event error received: \(error.localizedDescription)")
            self?.lastEventError = error
            // Could also show a user notification here
        }
        print("✅ APPCOORDINATOR: onError callback set")

        // Start event monitoring with error handling
        print("🚀 APPCOORDINATOR: Starting event monitoring...")
        do {
            try await events.start()
            print("✅ APPCOORDINATOR: Event monitoring started successfully")
        } catch {
            // Handle startup errors gracefully
            print("❌ APPCOORDINATOR: Failed to start event monitoring: \(error.localizedDescription)")
        }

        // DIAGNOSTIC: Verify callbacks are still set after starting
        print("📋 DIAGNOSTIC: Post-start callback verification:")
        print("  - onMouseMove: \(events.onMouseMove != nil ? "SET" : "NOT SET")")
        print("  - onClick: \(events.onClick != nil ? "SET" : "NOT SET")")
        print("  - onKey: \(events.onKey != nil ? "SET" : "NOT SET")")
        print("  - onError: \(events.onError != nil ? "SET" : "NOT SET")")
        print("  - isMonitoring: \(events.isMonitoring)")

        hotkey.register(keyCode: UInt32(prefs.hotkeyKeyCode), modifiers: UInt32(prefs.hotkeyModifiers)) { [weak self] in
            self?.toggleByHotkey()
        }

        // Loupe hold/release via hotkey press/release
        loupeHotkey.registerPressAndRelease(keyCode: UInt32(prefs.loupeHotkeyKeyCode), modifiers: UInt32(prefs.loupeHotkeyModifiers),
                                            onPress: { AppCoordinator.shared.loupePressed() },
                                            onRelease: { AppCoordinator.shared.loupeReleased() })
    }

    func applyEnabled() {
        print("🔧 APPCOORDINATOR: applyEnabled called - enabled: \(prefs.enabled)")
        overlay.setEnabled(prefs.enabled)
        spotlight.setCursorVisible(prefs.enabled)
        print("✅ APPCOORDINATOR: Applied enabled state to overlay and spotlight")
    }

    func promptAccessibility() {
        EventTapController.requestAccessibility()
    }

    /// Provides access to event monitoring state for UI binding
    var isEventMonitoringActive: Bool {
        events.isMonitoring
    }

    /// Stops event monitoring (useful for cleanup or debugging)
    func stopEventMonitoring() async {
        await events.stop()
    }

    /// Restarts event monitoring (useful for recovering from errors)
    func restartEventMonitoring() async {
        do {
            try await events.start()
            lastEventError = nil
        } catch {
            print("Failed to restart event monitoring: \(error.localizedDescription)")
        }
    }
}

extension AppCoordinator {
    func toggleByHotkey() {
        prefs.enabled.toggle()
        applyEnabled()
    }

    func hotkeyUpdated() {
        hotkey.register(keyCode: UInt32(prefs.hotkeyKeyCode), modifiers: UInt32(prefs.hotkeyModifiers)) { [weak self] in
            self?.toggleByHotkey()
        }
    }

    func loupePressed() { if prefs.loupeEnabled { magnifier.setActive(true) } }
    func loupeReleased() { magnifier.setActive(false) }

}

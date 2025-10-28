import SwiftUI
import ApplicationServices

@main
struct vCursorApp: App {
    @NSApplicationDelegateAdaptor(AppDelegate.self) var appDelegate
    @StateObject private var prefs = PreferencesStore.shared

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

@MainActor
final class AppDelegate: NSObject, NSApplicationDelegate {
    private var coordinator: AppCoordinator?

    func applicationDidFinishLaunching(_ notification: Notification) {
        print("🚀 APP: applicationDidFinishLaunching called")

        // CRITICAL DEBUG: Create test file to verify app launches
        do {
            let testData = "vCursor app launched at \(Date())\n"
            try testData.write(to: URL(fileURLWithPath: "/tmp/vcursor_launch.log"), atomically: true, encoding: .utf8)
        } catch {
            NSLog("Failed to write launch log: \(error)")
        }

        // DIAGNOSTIC: Comprehensive permission check
        performDetailedAccessibilityCheck()

        coordinator = AppCoordinator.shared
        print("🚀 APP: AppCoordinator instance created")

        // Start the coordinator asynchronously to handle modern async event monitoring
        Task {
            print("🚀 APP: Starting AppCoordinator...")
            await AppCoordinator.shared.start()
            print("✅ APP: AppCoordinator started")
        }
    }

    private func performDetailedAccessibilityCheck() {
        print("🔍 ACCESSIBILITY CHECK: Starting detailed permission verification...")

        // Check basic accessibility permission
        let isTrusted = AXIsProcessTrusted()
        print("🔍 ACCESSIBILITY: AXIsProcessTrusted() = \(isTrusted)")

        // Check with prompt option
        let options = [kAXTrustedCheckOptionPrompt.takeUnretainedValue() as String: false] as CFDictionary
        let isTrustedWithOptions = AXIsProcessTrustedWithOptions(options)
        print("🔍 ACCESSIBILITY: AXIsProcessTrustedWithOptions(no prompt) = \(isTrustedWithOptions)")

        // Get app bundle info
        if let bundleId = Bundle.main.bundleIdentifier {
            print("🔍 ACCESSIBILITY: Bundle ID = \(bundleId)")
        }

        if let appName = Bundle.main.object(forInfoDictionaryKey: "CFBundleName") as? String {
            print("🔍 ACCESSIBILITY: App Name = \(appName)")
        }

        // Check app activation policy
        let policy = NSApp.activationPolicy()
        print("🔍 ACCESSIBILITY: Current activation policy = \(policy.rawValue)")

        // Check if running in sandbox
        let environment = ProcessInfo.processInfo.environment
        let isSandboxed = environment["APP_SANDBOX_CONTAINER_ID"] != nil
        print("🔍 ACCESSIBILITY: Is sandboxed = \(isSandboxed)")

        // Final recommendation
        if !isTrusted {
            print("⚠️ ACCESSIBILITY: Permission NOT granted - user needs to enable in System Preferences")
            print("⚠️ ACCESSIBILITY: Go to System Preferences > Security & Privacy > Accessibility")
        } else {
            print("✅ ACCESSIBILITY: Permission granted - events should work")
        }

        print("🔍 ACCESSIBILITY CHECK: Complete\n")
    }
}

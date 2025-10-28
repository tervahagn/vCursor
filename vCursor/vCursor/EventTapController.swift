import AppKit
import Combine
import os.log

// MARK: - Error Types

enum EventTapError: Error, LocalizedError {
    case accessibilityPermissionDenied
    case eventTapCreationFailed
    case runLoopSourceCreationFailed
    case systemResourceUnavailable

    var errorDescription: String? {
        switch self {
        case .accessibilityPermissionDenied:
            return "Accessibility permission is required for vCursor to track mouse movements."
        case .eventTapCreationFailed:
            return "Failed to create system event tap. Please restart the application."
        case .runLoopSourceCreationFailed:
            return "Unable to create run loop source for event monitoring."
        case .systemResourceUnavailable:
            return "System resources are temporarily unavailable."
        }
    }

    var recoverySuggestion: String? {
        switch self {
        case .accessibilityPermissionDenied:
            return "Please grant accessibility permission in System Preferences > Security & Privacy > Accessibility."
        case .eventTapCreationFailed, .runLoopSourceCreationFailed:
            return "Restart the application or try logging out and logging back in."
        case .systemResourceUnavailable:
            return "Close other applications that may be using system resources and try again."
        }
    }
}

// MARK: - Input Event Types

enum InputEvent: Sendable {
    case mouseMove(CGPoint)
    case click(CGMouseButton, Int)
    case key(String)
}

// MARK: - Event Tap Controller

@MainActor
final class EventTapController: ObservableObject {
    // MARK: - Published Properties
    @Published private(set) var isMonitoring = false
    @Published private(set) var lastError: EventTapError?

    // MARK: - Callback Properties
    var onMouseMove: ((CGPoint) -> Void)?
    var onClick: ((CGMouseButton, Int) -> Void)?
    var onKey: ((String) -> Void)?
    var onError: ((EventTapError) -> Void)?

    // MARK: - Private Properties
    private let logger = Logger(subsystem: "com.example.vCursor", category: "EventTap")
    private let eventSubject = PassthroughSubject<InputEvent, Never>()
    private var cancellables = Set<AnyCancellable>()

    // DIAGNOSTIC: File logging for debugging
    private let debugLogURL = URL(fileURLWithPath: "/tmp/vcursor_debug.log")

    // Event tap resources
    nonisolated(unsafe) private var eventTap: CFMachPort?
    nonisolated(unsafe) private var runLoopSource: CFRunLoopSource?

    // Backup NSEvent monitors
    nonisolated(unsafe) private var mouseMonitor: Any?
    nonisolated(unsafe) private var keyboardMonitor: Any?

    // MARK: - Initialization

    init() {
        setupEventProcessing()
        debugLog("INIT: EventTapController initialized")
    }

    deinit {
        // Synchronous cleanup to prevent crashes
        Task { [weak self] in
            await self?.stop()
        }
    }

    // MARK: - Public Interface

    func start() async throws {
        await stop() // Clean stop first

        debugLog("🚀 STARTING EVENT MONITORING - FULL DIAGNOSTIC MODE")
        logger.info("🚀 STARTING EVENT MONITORING - FULL DIAGNOSTIC MODE")

        // DIAGNOSTIC: Check if callbacks are set
        let callbackStatus = "onMouseMove: \(self.onMouseMove != nil ? "SET" : "NOT SET"), onClick: \(self.onClick != nil ? "SET" : "NOT SET"), onKey: \(self.onKey != nil ? "SET" : "NOT SET")"
        debugLog("📋 DIAGNOSTIC: Callback status - \(callbackStatus)")
        logger.info("📋 DIAGNOSTIC: Callback status - \(callbackStatus)")

        // Check accessibility permission first
        let hasPermission = await checkAccessibilityPermission()
        debugLog("🔐 DIAGNOSTIC: Accessibility permission status: \(hasPermission ? "GRANTED" : "DENIED")")
        logger.info("🔐 DIAGNOSTIC: Accessibility permission status: \(hasPermission ? "GRANTED" : "DENIED")")

        guard hasPermission else {
            let error = EventTapError.accessibilityPermissionDenied
            debugLog("❌ ACCESSIBILITY DENIED - Cannot start event monitoring")
            await handleError(error)
            throw error
        }

        do {
            try await startEventTap()
            await MainActor.run {
                isMonitoring = true
            }
            debugLog("✅ EVENT TAP STARTED SUCCESSFULLY - Now monitoring events")
            logger.info("✅ EVENT TAP STARTED SUCCESSFULLY - Now monitoring events")
        } catch {
            debugLog("❌ EVENT TAP FAILED, falling back to NSEvent monitors: \(error.localizedDescription)")
            logger.error("❌ EVENT TAP FAILED, falling back to NSEvent monitors: \(error.localizedDescription)")
            await startBackupMonitors()
            await MainActor.run {
                isMonitoring = true
            }
            debugLog("🔄 FALLBACK: NSEvent monitors activated")
            logger.info("🔄 FALLBACK: NSEvent monitors activated")
        }

        // DIAGNOSTIC: Final status check
        let finalStatus = "isMonitoring=\(self.isMonitoring), eventTap=\(self.eventTap != nil ? "ACTIVE" : "NULL"), monitors=\(self.mouseMonitor != nil ? "ACTIVE" : "NULL")"
        debugLog("📊 FINAL STATUS: \(finalStatus)")
        logger.info("📊 FINAL STATUS: \(finalStatus)")
        NSLog("🚨 VCURSOR START COMPLETE: isMonitoring=%d, eventTap=%@, monitors=%@", self.isMonitoring, self.eventTap != nil ? "ACTIVE" : "NULL", self.mouseMonitor != nil ? "ACTIVE" : "NULL")
    }

    func stop() async {
        logger.info("Stopping event monitoring...")

        await MainActor.run {
            isMonitoring = false
        }

        await stopEventTap()
        await stopBackupMonitors()

        logger.info("Event monitoring stopped")
    }

    // MARK: - Private Event Processing Setup

    private func setupEventProcessing() {
        print("🔧 DIAGNOSTIC: Setting up event processing pipelines...")

        // Mouse move events: throttled to 60fps for performance
        eventSubject
            .compactMap { event -> CGPoint? in
                print("📥 PIPELINE: Received event: \(event)")
                if case .mouseMove(let point) = event {
                    print("📥 PIPELINE: Extracted mouse move point: \(point)")
                    return point
                }
                return nil
            }
            .throttle(for: .milliseconds(16), scheduler: DispatchQueue.main, latest: true)
            .sink { [weak self] point in
                print("📤 PIPELINE: Calling onMouseMove with point: \(point)")
                NSLog("🚨 VCURSOR DEBUG: onMouseMove called with (%.1f,%.1f)", point.x, point.y)
                guard let self = self else {
                    print("❌ PIPELINE: self is nil in onMouseMove sink")
                    return
                }
                guard let callback = self.onMouseMove else {
                    print("❌ PIPELINE: onMouseMove callback is nil!")
                    return
                }
                print("📤 PIPELINE: Executing onMouseMove callback")
                callback(point)
                print("✅ PIPELINE: onMouseMove callback executed successfully")
            }
            .store(in: &cancellables)

        print("✅ DIAGNOSTIC: Mouse move pipeline set up")

        // Click events: immediate processing for responsiveness
        eventSubject
            .compactMap { event -> (CGMouseButton, Int)? in
                if case .click(let button, let count) = event { return (button, count) }
                return nil
            }
            .receive(on: DispatchQueue.main)
            .sink { [weak self] button, count in
                self?.onClick?(button, count)
            }
            .store(in: &cancellables)

        // Keyboard events: light debouncing to handle rapid flag changes
        eventSubject
            .compactMap { event -> String? in
                if case .key(let key) = event { return key }
                return nil
            }
            .debounce(for: .milliseconds(1), scheduler: DispatchQueue.main)
            .sink { [weak self] key in
                self?.onKey?(key)
            }
            .store(in: &cancellables)
    }

    // MARK: - Event Tap Implementation

    nonisolated private func startEventTap() async throws {
        print("🔧 DIAGNOSTIC: Creating CGEventTap...")

        var mask: CGEventMask = 0
        mask |= CGEventMask(1 << CGEventType.mouseMoved.rawValue)
        mask |= CGEventMask(1 << CGEventType.leftMouseDown.rawValue)
        mask |= CGEventMask(1 << CGEventType.rightMouseDown.rawValue)
        mask |= CGEventMask(1 << CGEventType.otherMouseDown.rawValue)
        mask |= CGEventMask(1 << CGEventType.leftMouseDragged.rawValue)
        mask |= CGEventMask(1 << CGEventType.rightMouseDragged.rawValue)
        mask |= CGEventMask(1 << CGEventType.otherMouseDragged.rawValue)
        mask |= CGEventMask(1 << CGEventType.flagsChanged.rawValue)
        mask |= CGEventMask(1 << CGEventType.keyDown.rawValue)

        print("🔧 DIAGNOSTIC: Event mask created: \(mask)")

        guard let tap = CGEvent.tapCreate(
            tap: .cghidEventTap,
            place: .headInsertEventTap,
            options: .listenOnly,
            eventsOfInterest: mask,
            callback: eventTapCallback,
            userInfo: UnsafeMutableRawPointer(Unmanaged.passUnretained(self).toOpaque())
        ) else {
            print("❌ DIAGNOSTIC: CGEvent.tapCreate FAILED!")
            throw EventTapError.eventTapCreationFailed
        }

        print("✅ DIAGNOSTIC: CGEventTap created successfully: \(tap)")

        guard let source = CFMachPortCreateRunLoopSource(kCFAllocatorDefault, tap, 0) else {
            print("❌ DIAGNOSTIC: CFMachPortCreateRunLoopSource FAILED!")
            throw EventTapError.runLoopSourceCreationFailed
        }

        print("✅ DIAGNOSTIC: RunLoop source created successfully: \(source)")

        eventTap = tap
        runLoopSource = source

        CFRunLoopAddSource(CFRunLoopGetMain(), source, .commonModes)
        CGEvent.tapEnable(tap: tap, enable: true)

        print("✅ DIAGNOSTIC: EventTap enabled and added to main RunLoop")
    }

    nonisolated private func stopEventTap() async {
        if let tap = eventTap {
            CGEvent.tapEnable(tap: tap, enable: false)
        }
        if let source = runLoopSource {
            // Remove from the MAIN run loop where it was originally added
            DispatchQueue.main.sync {
                CFRunLoopRemoveSource(CFRunLoopGetMain(), source, .commonModes)
            }
        }
        runLoopSource = nil
        eventTap = nil
    }

    // MARK: - Backup NSEvent Monitors

    nonisolated private func startBackupMonitors() async {
        await stopBackupMonitors()

        mouseMonitor = NSEvent.addGlobalMonitorForEvents(matching: [
            .mouseMoved, .leftMouseDown, .rightMouseDown, .otherMouseDown,
            .leftMouseDragged, .rightMouseDragged, .otherMouseDragged
        ]) { [weak self] event in
            guard let self = self else { return }

            Task { @MainActor in
                await self.processNSEvent(event)
            }
        }

        keyboardMonitor = NSEvent.addGlobalMonitorForEvents(matching: [.keyDown, .flagsChanged]) { [weak self] event in
            guard let self = self else { return }

            Task { @MainActor in
                await self.processNSKeyboardEvent(event)
            }
        }
    }

    nonisolated private func stopBackupMonitors() async {
        if let monitor = mouseMonitor {
            NSEvent.removeMonitor(monitor)
            mouseMonitor = nil
        }
        if let monitor = keyboardMonitor {
            NSEvent.removeMonitor(monitor)
            keyboardMonitor = nil
        }
    }

    // MARK: - Event Processing

    private func processNSEvent(_ event: NSEvent) async {
        switch event.type {
        case .mouseMoved, .leftMouseDragged, .rightMouseDragged, .otherMouseDragged:
            let cocoaPoint = NSEvent.mouseLocation
            let quartzPoint = Self.toQuartzPoint(fromCocoa: cocoaPoint)
            eventSubject.send(.mouseMove(quartzPoint))

        case .leftMouseDown, .rightMouseDown, .otherMouseDown:
            let button: CGMouseButton = event.type == .leftMouseDown ? .left :
                                       (event.type == .rightMouseDown ? .right :
                                        CGMouseButton(rawValue: UInt32(event.buttonNumber)) ?? .left)
            let clicks = Int(event.clickCount)
            eventSubject.send(.click(button, clicks))

        default:
            break
        }
    }

    private func processNSKeyboardEvent(_ event: NSEvent) async {
        switch event.type {
        case .keyDown:
            if let characters = event.charactersIgnoringModifiers {
                let finalStr = characters == " " ? "␣" : characters.uppercased()
                eventSubject.send(.key(finalStr))
            }
        case .flagsChanged:
            let str = Self.describeModifiers(CGEventFlags(rawValue: UInt64(event.modifierFlags.rawValue)))
            if !str.isEmpty {
                eventSubject.send(.key(str))
            }
        default:
            break
        }
    }

    // MARK: - Utility Methods

    nonisolated private func checkAccessibilityPermission() async -> Bool {
        let trusted = AXIsProcessTrusted()
        print("🔐 DIAGNOSTIC: AXIsProcessTrusted() result: \(trusted)")

        if !trusted {
            print("🔐 DIAGNOSTIC: Requesting accessibility permission...")
            await requestAccessibilityPermission()

            // Check again after request
            let trustedAfterRequest = AXIsProcessTrusted()
            print("🔐 DIAGNOSTIC: AXIsProcessTrusted() after request: \(trustedAfterRequest)")
            return trustedAfterRequest
        }
        return trusted
    }

    nonisolated private func requestAccessibilityPermission() async {
        let opts = [kAXTrustedCheckOptionPrompt.takeUnretainedValue() as String: true] as CFDictionary
        AXIsProcessTrustedWithOptions(opts)
    }

    private func handleError(_ error: EventTapError) async {
        lastError = error
        onError?(error)
        logger.error("Event tap error: \(error.localizedDescription)")
    }

    nonisolated private static func toQuartzPoint(fromCocoa pt: CGPoint) -> CGPoint {
        // Convert using the MAIN screen's maxY; if main is nil, fall back to
        // the screen at (0,0) or the first screen.
        let primary = NSScreen.screens.first(where: { $0.frame.origin.equalTo(.zero) }) ?? NSScreen.main ?? NSScreen.screens.first
        let maxY = primary?.frame.maxY ?? 0
        return CGPoint(x: pt.x, y: maxY - pt.y)
    }

    // MARK: - Static Utility Methods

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

    nonisolated static func describeModifiers(_ flags: CGEventFlags) -> String {
        var parts: [String] = []
        if flags.contains(.maskCommand) { parts.append("⌘") }
        if flags.contains(.maskControl) { parts.append("⌃") }
        if flags.contains(.maskAlternate) { parts.append("⌥") }
        if flags.contains(.maskShift) { parts.append("⇧") }
        return parts.joined()
    }

    // MARK: - Debug Logging

    private func debugLog(_ message: String) {
        let timestamp = DateFormatter().string(from: Date())
        let logMessage = "[\(timestamp)] \(message)\n"
        print(logMessage)
        NSLog("🚨 VCURSOR: \(message)")

        // Write to debug file
        DispatchQueue.global(qos: .utility).async { [debugLogURL] in
            do {
                if !FileManager.default.fileExists(atPath: debugLogURL.path) {
                    FileManager.default.createFile(atPath: debugLogURL.path, contents: nil)
                }
                let handle = try FileHandle(forWritingTo: debugLogURL)
                handle.seekToEndOfFile()
                handle.write(logMessage.data(using: .utf8) ?? Data())
                handle.closeFile()
            } catch {
                print("Failed to write debug log: \(error)")
            }
        }
    }
}

// MARK: - Event Tap Callback

nonisolated private func eventTapCallback(
    proxy: CGEventTapProxy,
    type: CGEventType,
    event: CGEvent,
    refcon: UnsafeMutableRawPointer?
) -> Unmanaged<CGEvent>? {
    // DIAGNOSTIC: Log every callback invocation
    print("🎯 CALLBACK INVOKED: type=\(type.rawValue), event=\(event)")
    NSLog("🚨 VCURSOR CALLBACK: type=%u", type.rawValue)

    // Immediate file logging for callback
    let logMessage = "[CALLBACK] type=\(type.rawValue), location=\(event.location)\n"
    do {
        let url = URL(fileURLWithPath: "/tmp/vcursor_debug.log")
        if !FileManager.default.fileExists(atPath: url.path) {
            FileManager.default.createFile(atPath: url.path, contents: nil)
        }
        let handle = try FileHandle(forWritingTo: url)
        handle.seekToEndOfFile()
        handle.write(logMessage.data(using: .utf8) ?? Data())
        handle.closeFile()
    } catch { }

    guard let refcon = refcon else {
        print("❌ CALLBACK ERROR: refcon is nil")
        return Unmanaged.passUnretained(event)
    }

    let controller = Unmanaged<EventTapController>.fromOpaque(refcon).takeUnretainedValue()
    print("✅ CALLBACK: Successfully got controller reference")

    // CRITICAL FIX: Extract CGEvent data IMMEDIATELY before it becomes invalid
    controller.processCGEventSync(type: type, event: event)

    return Unmanaged.passUnretained(event)
}

// MARK: - CGEvent Processing Extension

extension EventTapController {
    // CRITICAL FIX: Synchronous processing to extract data before CGEvent becomes invalid
    nonisolated func processCGEventSync(type: CGEventType, event: CGEvent) {
        print("🔄 PROCESSING EVENT: type=\(type), location=\(event.location)")

        // File log for processCGEventSync
        let logMessage = "[PROCESS] type=\(type.rawValue), location=\(event.location)\n"
        do {
            let url = URL(fileURLWithPath: "/tmp/vcursor_debug.log")
            if !FileManager.default.fileExists(atPath: url.path) {
                FileManager.default.createFile(atPath: url.path, contents: nil)
            }
            let handle = try FileHandle(forWritingTo: url)
            handle.seekToEndOfFile()
            handle.write(logMessage.data(using: .utf8) ?? Data())
            handle.closeFile()
        } catch { }

        switch type {
        case .mouseMoved, .leftMouseDragged, .rightMouseDragged, .otherMouseDragged:
            let location = event.location // Extract immediately!
            print("🖱️ MOUSE MOVE: location=\(location) - Sending to eventSubject")
            DispatchQueue.main.async { [weak self] in
                print("🖱️ MOUSE MOVE: Dispatching to main queue")
                guard let self = self else {
                    print("❌ MOUSE MOVE: self is nil")
                    return
                }
                print("🖱️ MOUSE MOVE: Sending .mouseMove(\(location)) to eventSubject")
                self.eventSubject.send(.mouseMove(location))
                print("🖱️ MOUSE MOVE: Event sent successfully")
            }

        case .leftMouseDown, .rightMouseDown, .otherMouseDown:
            let btn = CGMouseButton(rawValue: UInt32(event.getIntegerValueField(.mouseEventButtonNumber))) ?? .left
            let clicks = Int(event.getIntegerValueField(.mouseEventClickState))
            print("🖱️ CLICK: button=\(btn), clicks=\(clicks)")
            DispatchQueue.main.async { [weak self] in
                self?.eventSubject.send(.click(btn, clicks))
            }

        case .flagsChanged:
            let str = Self.describeModifiers(event.flags) // Extract immediately!
            if !str.isEmpty {
                print("⌨️ FLAGS: \(str)")
                DispatchQueue.main.async { [weak self] in
                    self?.eventSubject.send(.key(str))
                }
            }

        case .keyDown:
            if let str = event.unicodeString, !str.isEmpty { // Extract immediately!
                let finalStr = str == " " ? "␣" : str.uppercased()
                print("⌨️ KEY: \(finalStr)")
                DispatchQueue.main.async { [weak self] in
                    self?.eventSubject.send(.key(finalStr))
                }
            }

        default:
            print("❓ UNKNOWN EVENT TYPE: \(type)")
            break
        }
    }

    // Keep the async version for NSEvent processing
    private func processCGEvent(type: CGEventType, event: CGEvent) async {
        // This method is now only used for NSEvent fallback processing
        processCGEventSync(type: type, event: event)
    }
}

// MARK: - CGEvent Extensions

private extension CGEvent {
    var unicodeString: String? {
        var length: Int = 0
        let maxLen = 4
        var buffer = [UniChar](repeating: 0, count: maxLen)
        keyboardGetUnicodeString(maxStringLength: maxLen, actualStringLength: &length, unicodeString: &buffer)
        return length > 0 ? String(utf16CodeUnits: buffer, count: length) : nil
    }
}

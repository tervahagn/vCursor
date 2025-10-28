import Carbon
import AppKit
import SwiftUI

final class HotkeyRegistrar {
    private var hotKeyRef: EventHotKeyRef?
    private var eventHandler: EventHandlerRef?
    private var pressHandler: (() -> Void)?
    private var onPress: (() -> Void)?
    private var onRelease: (() -> Void)?

    func register(keyCode: UInt32, modifiers: UInt32, handler: @escaping () -> Void) {
        unregister()
        pressHandler = handler

        var hotKeyID = EventHotKeyID(signature: OSType(fourCC("vCur")), id: 1)
        RegisterEventHotKey(keyCode, modifiers, hotKeyID, GetEventDispatcherTarget(), 0, &hotKeyRef)

        var spec = EventTypeSpec(eventClass: OSType(kEventClassKeyboard), eventKind: UInt32(kEventHotKeyPressed))
        let selfPtr = UnsafeMutableRawPointer(Unmanaged.passUnretained(self).toOpaque())
        InstallEventHandler(GetEventDispatcherTarget(), { (_, _, userData) -> OSStatus in
            guard let userData = userData else { return noErr }
            let reg = Unmanaged<HotkeyRegistrar>.fromOpaque(userData).takeUnretainedValue()
            reg.pressHandler?()
            return noErr
        }, 1, &spec, selfPtr, &eventHandler)
    }

    func registerPressAndRelease(keyCode: UInt32, modifiers: UInt32, onPress: @escaping () -> Void, onRelease: @escaping () -> Void) {
        unregister()
        self.onPress = onPress
        self.onRelease = onRelease

        var hotKeyID = EventHotKeyID(signature: OSType(fourCC("vLou")), id: 2)
        RegisterEventHotKey(keyCode, modifiers, hotKeyID, GetEventDispatcherTarget(), 0, &hotKeyRef)

        var specs: [EventTypeSpec] = [
            EventTypeSpec(eventClass: OSType(kEventClassKeyboard), eventKind: UInt32(kEventHotKeyPressed)),
            EventTypeSpec(eventClass: OSType(kEventClassKeyboard), eventKind: UInt32(kEventHotKeyReleased))
        ]
        let selfPtr = UnsafeMutableRawPointer(Unmanaged.passUnretained(self).toOpaque())
        InstallEventHandler(GetEventDispatcherTarget(), { (_, event, userData) -> OSStatus in
            guard let userData = userData else { return noErr }
            let reg = Unmanaged<HotkeyRegistrar>.fromOpaque(userData).takeUnretainedValue()
            let kind = GetEventKind(event)
            if kind == UInt32(kEventHotKeyPressed) {
                reg.onPress?()
            } else if kind == UInt32(kEventHotKeyReleased) {
                reg.onRelease?()
            }
            return noErr
        }, specs.count, &specs, selfPtr, &eventHandler)
    }

    func unregister() {
        if let hk = hotKeyRef { UnregisterEventHotKey(hk) }
        if let eh = eventHandler { RemoveEventHandler(eh) }
        hotKeyRef = nil
        eventHandler = nil
        pressHandler = nil
        onPress = nil
        onRelease = nil
    }
}

private func fourCC(_ s: String) -> UInt32 {
    var result: UInt32 = 0
    for c in s.utf8 { result = (result << 8) | UInt32(c) }
    return result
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
                return event
            case .keyDown:
                let keyCode = UInt32(event.keyCode)
                let mods = event.modifierFlags.carbonFlags
                prefs.hotkeyKeyCode = Int(keyCode)
                prefs.hotkeyModifiers = Int(mods)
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
        let mods = UInt32(prefs.hotkeyModifiers)
        if mods & UInt32(cmdKey) != 0 { parts.append("⌘") }
        if mods & UInt32(shiftKey) != 0 { parts.append("⇧") }
        if mods & UInt32(optionKey) != 0 { parts.append("⌥") }
        if mods & UInt32(controlKey) != 0 { parts.append("⌃") }
        return parts.joined() + KeyCodeNames.name(for: UInt32(prefs.hotkeyKeyCode))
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

import Foundation
import CoreGraphics
import AppKit

/// System action types that discrete gestures can trigger.
public enum PresetSystemAction: String, CaseIterable, Codable, Identifiable {
    case none = "None"
    case missionControl = "Mission Control"
    case showDesktop = "Show Desktop"
    case mediaPlayPause = "Play / Pause Media"
    case muteVolume = "Mute Volume"
    case nextTrack = "Next Track"
    case previousTrack = "Previous Track"

    public var id: String { rawValue }
}

/// Utility for dispatching mouse and keyboard events using Quartz CoreGraphics CGEvent.
public class EventSimulator {
    public static let shared = EventSimulator()

    public init() {}

    /// Moves mouse cursor to specified global point.
    public func moveMouse(to point: CGPoint) {
        guard let event = CGEvent(
            mouseEventSource: nil,
            mouseType: .mouseMoved,
            mouseCursorPosition: point,
            mouseButton: .left
        ) else { return }

        event.post(tap: .cghidEventTap)
    }

    /// Drags mouse cursor (left button down) to specified global point.
    public func dragMouse(to point: CGPoint) {
        guard let event = CGEvent(
            mouseEventSource: nil,
            mouseType: .leftMouseDragged,
            mouseCursorPosition: point,
            mouseButton: .left
        ) else { return }

        event.post(tap: .cghidEventTap)
    }

    /// Sends a left click down/up pair at position.
    public func leftClick(at point: CGPoint) {
        guard let mouseDown = CGEvent(
            mouseEventSource: nil,
            mouseType: .leftMouseDown,
            mouseCursorPosition: point,
            mouseButton: .left
        ), let mouseUp = CGEvent(
            mouseEventSource: nil,
            mouseType: .leftMouseUp,
            mouseCursorPosition: point,
            mouseButton: .left
        ) else { return }

        mouseDown.post(tap: .cghidEventTap)
        mouseUp.post(tap: .cghidEventTap)
    }

    /// Sends a right click down/up pair at position.
    public func rightClick(at point: CGPoint) {
        guard let mouseDown = CGEvent(
            mouseEventSource: nil,
            mouseType: .rightMouseDown,
            mouseCursorPosition: point,
            mouseButton: .right
        ), let mouseUp = CGEvent(
            mouseEventSource: nil,
            mouseType: .rightMouseUp,
            mouseCursorPosition: point,
            mouseButton: .right
        ) else { return }

        mouseDown.post(tap: .cghidEventTap)
        mouseUp.post(tap: .cghidEventTap)
    }

    /// Sends a left mouse down event at position (for start of drag).
    public func leftMouseDown(at point: CGPoint) {
        guard let mouseDown = CGEvent(
            mouseEventSource: nil,
            mouseType: .leftMouseDown,
            mouseCursorPosition: point,
            mouseButton: .left
        ) else { return }

        mouseDown.post(tap: .cghidEventTap)
    }

    /// Sends a left mouse up event at position (for end of drag).
    public func leftMouseUp(at point: CGPoint) {
        guard let mouseUp = CGEvent(
            mouseEventSource: nil,
            mouseType: .leftMouseUp,
            mouseCursorPosition: point,
            mouseButton: .left
        ) else { return }

        mouseUp.post(tap: .cghidEventTap)
    }

    /// Sends scroll wheel events with vertical delta lines.
    public func scroll(verticalDelta: Int32) {
        guard let scrollEvent = CGEvent(
            mouseEventSource: nil,
            mouseType: .scrollWheel,
            mouseCursorPosition: .zero,
            mouseButton: .left
        ) else { return }

        scrollEvent.setIntegerValueField(.scrollWheelEventDeltaAxis1, value: Int64(verticalDelta))
        scrollEvent.post(tap: .cghidEventTap)
    }

    /// Triggers preset system actions.
    public func triggerAction(_ action: PresetSystemAction) {
        switch action {
        case .none:
            break
        case .missionControl:
            // Shortcut: Ctrl + Up Arrow
            postKeyCombination(virtualKey: 126, flags: .maskControl)
        case .showDesktop:
            // Shortcut: Cmd + F3 (or Fn + F11 depending on system, standard F11 virtual key 103)
            postKeyCombination(virtualKey: 103, flags: [])
        case .mediaPlayPause:
            postSystemDefinedKey(key: 16) // NX_KEYTYPE_PLAY
        case .muteVolume:
            postSystemDefinedKey(key: 7)  // NX_KEYTYPE_MUTE
        case .nextTrack:
            postSystemDefinedKey(key: 17) // NX_KEYTYPE_NEXT
        case .previousTrack:
            postSystemDefinedKey(key: 18) // NX_KEYTYPE_PREVIOUS
        }
    }

    /// Posts a simulated key stroke combination.
    public func postKeyCombination(virtualKey: CGKeyCode, flags: CGEventFlags) {
        guard let keyDown = CGEvent(keyboardEventSource: nil, virtualKey: virtualKey, keyDown: true),
              let keyUp = CGEvent(keyboardEventSource: nil, virtualKey: virtualKey, keyDown: false) else { return }

        keyDown.flags = flags
        keyUp.flags = flags

        keyDown.post(tap: .cghidEventTap)
        keyUp.post(tap: .cghidEventTap)
    }

    /// Posts media/special system-defined keys via NSEvent.
    private func postSystemDefinedKey(key: Int32) {
        let evDown = NSEvent.otherEvent(
            with: .systemDefined,
            location: .zero,
            modifierFlags: [],
            timestamp: 0,
            windowNumber: 0,
            context: nil,
            subtype: 8,
            data1: Int((key << 16) | (0x0A << 8)),
            data2: -1
        )
        let evUp = NSEvent.otherEvent(
            with: .systemDefined,
            location: .zero,
            modifierFlags: [],
            timestamp: 0,
            windowNumber: 0,
            context: nil,
            subtype: 8,
            data1: Int((key << 16) | (0x0B << 8)),
            data2: -1
        )

        evDown?.cgEvent?.post(tap: .cghidEventTap)
        evUp?.cgEvent?.post(tap: .cghidEventTap)
    }
}

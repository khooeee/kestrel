import AppKit

/// Moves the real cursor by posting mouse-move events, so apps see hover just
/// as if the mouse had moved. Needs the Accessibility permission.
///
/// Points are in global Quartz coordinates: origin at the top left of the main
/// display, y growing downward.
@MainActor
final class CursorMover {
    /// Stamped on every event Kestrel posts, so they aren't mistaken for the user's hand.
    private static let tag: Int64 = 0x4B45_5354
    private var lastPosted: (point: CGPoint, time: TimeInterval)?

    /// Where the cursor is now.
    var location: CGPoint {
        CGEvent(source: nil)?.location ?? .zero
    }

    /// Whether any mouse or trackpad button is held, such as during a drag.
    var isButtonDown: Bool {
        NSEvent.pressedMouseButtons != 0
    }

    func move(to point: CGPoint) {
        guard let event = CGEvent(mouseEventSource: nil, mouseType: .mouseMoved, mouseCursorPosition: point, mouseButton: .left) else {
            return
        }
        event.setIntegerValueField(.eventSourceUserData, value: Self.tag)
        event.post(tap: .cghidEventTap)
        lastPosted = (point, ProcessInfo.processInfo.systemUptime)
    }

    /// Whether `event` is one Kestrel posted. Falls back to matching the last
    /// posted position in case the stamp doesn't survive.
    func isOwn(_ event: NSEvent) -> Bool {
        guard let cgEvent = event.cgEvent else { return false }
        if cgEvent.getIntegerValueField(.eventSourceUserData) == Self.tag {
            return true
        }
        guard event.type == .mouseMoved, let lastPosted,
              ProcessInfo.processInfo.systemUptime - lastPosted.time < 0.1
        else { return false }
        return hypot(cgEvent.location.x - lastPosted.point.x, cgEvent.location.y - lastPosted.point.y) < 1.5
    }
}

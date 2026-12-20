import AppKit
import KestrelCore

/// One display's position and physical size, and conversions from screen
/// fractions (origin bottom-left) to points.
struct ScreenGeometry {
    let displayID: CGDirectDisplayID
    /// The screen's frame in global AppKit coordinates.
    let frame: CGRect
    /// Physical size in millimeters, or zero when the display doesn't report it.
    let millimeters: CGSize

    init?(screen: NSScreen) {
        guard let number = screen.deviceDescription[NSDeviceDescriptionKey("NSScreenNumber")] as? NSNumber else {
            return nil
        }
        displayID = number.uint32Value
        frame = screen.frame
        millimeters = CGDisplayScreenSize(displayID)
    }

    /// The screen the pointer is on, else the main screen.
    @MainActor
    static func screenUnderPointer() -> NSScreen? {
        let pointer = NSEvent.mouseLocation
        return NSScreen.screens.first { NSMouseInRect(pointer, $0.frame, false) } ?? NSScreen.main
    }

    /// The connected screen with `displayID`, if any.
    @MainActor
    static func screen(withID displayID: CGDirectDisplayID) -> NSScreen? {
        NSScreen.screens.first { ScreenGeometry(screen: $0)?.displayID == displayID }
    }

    /// A point inside a full-screen window or view on this screen.
    func localPoint(fromFraction fraction: CGPoint) -> CGPoint {
        CGPoint(x: fraction.x * frame.width, y: fraction.y * frame.height)
    }

    /// A calibration's average check-dot error in centimeters, or in points
    /// when the display doesn't report its physical size.
    func describeError(of result: CalibrationResult) -> String {
        if millimeters.width > 0, millimeters.height > 0 {
            return String(format: "%.1f cm", result.meanError(on: millimeters) / 10)
        }
        return String(format: "%.0f points", result.meanError(on: frame.size))
    }
}

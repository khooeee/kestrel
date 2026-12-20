import AppKit

/// The dot to look at: a white disc that shrinks as samples are collected,
/// with a small red center to focus on.
final class CalibrationDotView: NSView {
    static let size: CGFloat = 48
    private static let fullRadius: CGFloat = 20
    private static let smallestRadius: CGFloat = 7

    /// 0 while the eyes settle, rising to 1 when the dot is done.
    var progress = 0.0 {
        didSet {
            if progress != oldValue { needsDisplay = true }
        }
    }

    override func draw(_ dirtyRect: NSRect) {
        let center = CGPoint(x: bounds.midX, y: bounds.midY)
        let radius = Self.fullRadius - (Self.fullRadius - Self.smallestRadius) * progress
        NSColor.white.setFill()
        NSBezierPath(ovalIn: circle(center, radius)).fill()
        NSColor.systemRed.setFill()
        NSBezierPath(ovalIn: circle(center, 3)).fill()
    }

    private func circle(_ center: CGPoint, _ radius: CGFloat) -> CGRect {
        CGRect(x: center.x - radius, y: center.y - radius, width: radius * 2, height: radius * 2)
    }
}

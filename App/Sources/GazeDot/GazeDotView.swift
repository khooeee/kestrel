import AppKit

/// A see-through view with one dot marking where Kestrel thinks you're looking.
///
/// The dot is a layer that moves each frame, so the full-screen view itself is
/// never redrawn.
final class GazeDotView: NSView {
    private static let radius: CGFloat = 14
    private let dot = CAShapeLayer()

    override init(frame frameRect: NSRect) {
        super.init(frame: frameRect)
        let root = CALayer()
        layer = root
        wantsLayer = true

        let diameter = Self.radius * 2
        dot.bounds = CGRect(x: 0, y: 0, width: diameter, height: diameter)
        dot.path = CGPath(ellipseIn: dot.bounds, transform: nil)
        dot.fillColor = NSColor.systemRed.withAlphaComponent(0.55).cgColor
        dot.strokeColor = NSColor.white.cgColor
        dot.lineWidth = 2
        dot.isHidden = true
        dot.actions = ["position": NSNull(), "hidden": NSNull()]
        root.addSublayer(dot)
    }

    @available(*, unavailable)
    required init?(coder: NSCoder) {
        fatalError("init(coder:) is not used")
    }

    /// Moves the dot to `point`, kept inside the screen, or hides it when nil.
    func show(at point: CGPoint?) {
        guard let point else {
            dot.isHidden = true
            return
        }
        let inset = Self.radius + 2
        dot.position = CGPoint(
            x: min(max(point.x, inset), bounds.width - inset),
            y: min(max(point.y, inset), bounds.height - inset)
        )
        dot.isHidden = false
    }

    override func viewDidChangeBackingProperties() {
        super.viewDidChangeBackingProperties()
        dot.contentsScale = window?.backingScaleFactor ?? 2
    }
}

import AppKit

/// The full-screen calibration picture: a dimmed screen with the dot to look
/// at, short instructions, and at the end the check dots with Kestrel's guesses.
///
/// The dot is its own small view, so moving and shrinking it doesn't redraw the
/// whole screen.
final class CalibrationView: NSView {
    enum Command {
        case save, redo, cancel
    }

    var onCommand: ((Command) -> Void)?

    /// Large text in the middle of the screen.
    var message: String? {
        didSet { if message != oldValue { needsDisplay = true } }
    }

    /// Smaller text under the middle of the screen.
    var instructions: String? {
        didSet { if instructions != oldValue { needsDisplay = true } }
    }

    /// Check dots in view coordinates, with where Kestrel thought you looked.
    var checks: [(target: CGPoint, estimate: CGPoint)] = [] {
        didSet { needsDisplay = true }
    }

    private let dot = CalibrationDotView(frame: CGRect(x: 0, y: 0, width: CalibrationDotView.size, height: CalibrationDotView.size))

    override init(frame frameRect: NSRect) {
        super.init(frame: frameRect)
        wantsLayer = true
        layer?.backgroundColor = NSColor.black.withAlphaComponent(0.88).cgColor
        dot.isHidden = true
        addSubview(dot)
    }

    @available(*, unavailable)
    required init?(coder: NSCoder) {
        fatalError("init(coder:) is not used")
    }

    func showDot(at point: CGPoint, progress: Double) {
        dot.setFrameOrigin(CGPoint(x: point.x - CalibrationDotView.size / 2, y: point.y - CalibrationDotView.size / 2))
        dot.progress = progress
        dot.isHidden = false
    }

    func hideDot() {
        dot.isHidden = true
    }

    override var acceptsFirstResponder: Bool { true }

    override func keyDown(with event: NSEvent) {
        switch event.keyCode {
        case 53: onCommand?(.cancel)
        case 36, 76: onCommand?(.save)
        default:
            if event.charactersIgnoringModifiers?.lowercased() == "r" {
                onCommand?(.redo)
            } else {
                super.keyDown(with: event)
            }
        }
    }

    override func draw(_ dirtyRect: NSRect) {
        for check in checks {
            drawCheck(target: check.target, estimate: check.estimate)
        }
        if let message {
            draw(message, size: 24, color: .white, centeredAt: CGPoint(x: bounds.midX, y: bounds.midY))
        }
        if let instructions {
            draw(instructions, size: 15, color: NSColor.white.withAlphaComponent(0.7), centeredAt: CGPoint(x: bounds.midX, y: bounds.midY - 90))
        }
    }

    private func drawCheck(target: CGPoint, estimate: CGPoint) {
        let line = NSBezierPath()
        line.move(to: target)
        line.line(to: estimate)
        line.lineWidth = 1.5
        NSColor.white.withAlphaComponent(0.5).setStroke()
        line.stroke()

        let ring = NSBezierPath(ovalIn: CGRect(x: target.x - 14, y: target.y - 14, width: 28, height: 28))
        ring.lineWidth = 2
        NSColor.white.setStroke()
        ring.stroke()

        NSColor.systemRed.setFill()
        NSBezierPath(ovalIn: CGRect(x: estimate.x - 6, y: estimate.y - 6, width: 12, height: 12)).fill()
    }

    private func draw(_ text: String, size: CGFloat, color: NSColor, centeredAt center: CGPoint) {
        let paragraph = NSMutableParagraphStyle()
        paragraph.alignment = .center
        let attributes: [NSAttributedString.Key: Any] = [
            .font: NSFont.systemFont(ofSize: size, weight: .medium),
            .foregroundColor: color,
            .paragraphStyle: paragraph,
        ]
        let width = min(bounds.width - 80, 720)
        let height = (text as NSString).boundingRect(
            with: CGSize(width: width, height: .greatestFiniteMagnitude),
            options: [.usesLineFragmentOrigin],
            attributes: attributes
        ).height
        let rect = CGRect(x: center.x - width / 2, y: center.y - height / 2, width: width, height: height)
        (text as NSString).draw(with: rect, options: [.usesLineFragmentOrigin], attributes: attributes)
    }
}

import AppKit
import KestrelCore

/// The debug window: the camera picture with what the tracker sees drawn on
/// top, and live readouts underneath.
@MainActor
final class DebugWindowController: NSWindowController, NSWindowDelegate {
    var onClose: (() -> Void)?
    private let preview = PreviewView()
    private let statsLabel = NSTextField(labelWithString: "")
    private var meter = FrameRateMeter()

    init() {
        let window = NSWindow(
            contentRect: NSRect(x: 0, y: 0, width: 760, height: 560),
            styleMask: [.titled, .closable, .miniaturizable, .resizable],
            backing: .buffered,
            defer: false
        )
        window.title = "Kestrel Debug"
        window.isReleasedWhenClosed = false
        window.minSize = NSSize(width: 420, height: 360)
        super.init(window: window)
        window.delegate = self
        window.contentView = makeContent()
        window.center()
        window.setFrameAutosaveName("DebugWindow")
    }

    @available(*, unavailable)
    required init?(coder: NSCoder) {
        fatalError("init(coder:) is not used")
    }

    func show(_ frame: TrackingFrame) {
        preview.show(frame)
        statsLabel.stringValue = frame.failure ?? TrackingStatsText.make(frame: frame, fps: meter.record(frame.time))
    }

    func showMessage(_ message: String) {
        statsLabel.stringValue = message
    }

    func windowWillClose(_ notification: Notification) {
        preview.clear()
        onClose?()
    }

    private func makeContent() -> NSView {
        statsLabel.font = .monospacedSystemFont(ofSize: 12, weight: .regular)
        statsLabel.maximumNumberOfLines = 4
        statsLabel.lineBreakMode = .byTruncatingTail

        let content = NSView()
        for view in [preview, statsLabel] as [NSView] {
            view.translatesAutoresizingMaskIntoConstraints = false
            content.addSubview(view)
        }
        NSLayoutConstraint.activate([
            preview.topAnchor.constraint(equalTo: content.topAnchor),
            preview.leadingAnchor.constraint(equalTo: content.leadingAnchor),
            preview.trailingAnchor.constraint(equalTo: content.trailingAnchor),
            statsLabel.topAnchor.constraint(equalTo: preview.bottomAnchor, constant: 10),
            statsLabel.leadingAnchor.constraint(equalTo: content.leadingAnchor, constant: 12),
            statsLabel.trailingAnchor.constraint(equalTo: content.trailingAnchor, constant: -12),
            statsLabel.bottomAnchor.constraint(equalTo: content.bottomAnchor, constant: -12),
            // Room for four lines, so the picture doesn't jump when the text changes.
            statsLabel.heightAnchor.constraint(equalToConstant: 64),
        ])
        return content
    }
}

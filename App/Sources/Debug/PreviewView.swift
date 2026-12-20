import AppKit
import AVFoundation

/// Shows camera frames mirrored, like looking in a mirror, with the face
/// overlay drawn on top and mirrored with them.
final class PreviewView: NSView {
    private let videoLayer = CALayer()
    private let overlay = FaceOverlayLayer()
    private var imageSize = CGSize(width: 16, height: 9)
    /// Kept so the camera doesn't reuse the buffer while it is on screen.
    private var shownFrame: TrackingFrame?

    override init(frame frameRect: NSRect) {
        super.init(frame: frameRect)
        // Setting the layer before `wantsLayer` makes this view own its layer tree.
        let root = CALayer()
        root.backgroundColor = NSColor.black.cgColor
        layer = root
        wantsLayer = true

        videoLayer.contentsGravity = .resize
        videoLayer.transform = CATransform3DMakeScale(-1, 1, 1)
        videoLayer.actions = FaceOverlayLayer.noAnimations
        videoLayer.addSublayer(overlay)
        root.addSublayer(videoLayer)
    }

    @available(*, unavailable)
    required init?(coder: NSCoder) {
        fatalError("init(coder:) is not used")
    }

    func show(_ frame: TrackingFrame) {
        shownFrame = frame
        if frame.imageSize != imageSize {
            imageSize = frame.imageSize
            layoutVideo()
        }
        // Vision and Core Animation both put the origin at the bottom left, so
        // the overlay lines up with the picture without flipping.
        videoLayer.contents = CVPixelBufferGetIOSurface(frame.pixelBuffer)?.takeUnretainedValue()
        overlay.show(frame.face)
    }

    func clear() {
        shownFrame = nil
        videoLayer.contents = nil
        overlay.show(nil)
    }

    override func layout() {
        super.layout()
        layoutVideo()
    }

    override func viewDidChangeBackingProperties() {
        super.viewDidChangeBackingProperties()
        overlay.setScale(window?.backingScaleFactor ?? 2)
    }

    /// Fits the picture inside the view without stretching it.
    private func layoutVideo() {
        let fit = AVMakeRect(aspectRatio: imageSize, insideRect: bounds)
        videoLayer.bounds = CGRect(origin: .zero, size: fit.size)
        videoLayer.position = CGPoint(x: fit.midX, y: fit.midY)
        overlay.frame = videoLayer.bounds
    }
}

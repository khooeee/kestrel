import CoreVideo
import KestrelCore

/// One analyzed camera frame: the picture and what the tracker found in it.
///
/// `CVPixelBuffer` isn't marked `Sendable`, but nothing writes to a frame once
/// the camera hands it over, so passing it to the main thread is safe. Holding
/// the buffer also keeps the camera from reusing it while it is on screen.
struct TrackingFrame: @unchecked Sendable {
    let pixelBuffer: CVPixelBuffer
    /// The largest face in the frame, or nil when there is none.
    let face: FaceSnapshot?
    let model: GazeModel
    let features: GazeFeatures?
    /// Capture time in seconds.
    let time: TimeInterval
    var failure: String? = nil

    var imageSize: CGSize {
        CGSize(width: CVPixelBufferGetWidth(pixelBuffer), height: CVPixelBufferGetHeight(pixelBuffer))
    }
}

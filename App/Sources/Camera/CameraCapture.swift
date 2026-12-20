import AVFoundation

/// Streams frames from one camera.
///
/// All capture work, including the frame handler, runs on a private serial
/// queue. Frames that arrive while the handler is still busy are dropped, so a
/// slow handler lowers the frame rate instead of adding delay.
final class CameraCapture: NSObject, AVCaptureVideoDataOutputSampleBufferDelegate, @unchecked Sendable {
    /// Receives each frame and its capture time in seconds, on the capture queue.
    typealias FrameHandler = @Sendable (CVPixelBuffer, TimeInterval) -> Void

    // Everything below is touched only on `queue`, which is what makes sharing
    // this object across threads safe.
    private let queue = DispatchQueue(label: "kestrel.camera", qos: .userInteractive)
    private let session = AVCaptureSession()
    private let output = AVCaptureVideoDataOutput()
    private var handler: FrameHandler?

    override init() {
        super.init()
        // BGRA frames can be shown directly by Core Animation and read by Vision.
        output.videoSettings = [kCVPixelBufferPixelFormatTypeKey as String: kCVPixelFormatType_32BGRA]
        output.alwaysDiscardsLateVideoFrames = true
        output.setSampleBufferDelegate(self, queue: queue)
    }

    /// Switches to the camera with `deviceID` and starts streaming to `onFrame`.
    /// Calls `onFailure` on the capture queue when the camera can't be opened.
    func start(deviceID: String, onFrame: @escaping FrameHandler, onFailure: @escaping @Sendable () -> Void) {
        queue.async { [self] in
            handler = onFrame
            guard configure(deviceID: deviceID) else {
                session.stopRunning()
                onFailure()
                return
            }
            if !session.isRunning {
                session.startRunning()
            }
        }
    }

    func stop() {
        queue.async { [self] in
            handler = nil
            session.stopRunning()
        }
    }

    private func configure(deviceID: String) -> Bool {
        session.beginConfiguration()
        defer { session.commitConfiguration() }
        session.inputs.forEach(session.removeInput)
        guard let device = AVCaptureDevice(uniqueID: deviceID),
              let input = try? AVCaptureDeviceInput(device: device),
              session.canAddInput(input)
        else { return false }
        session.addInput(input)
        if !session.outputs.contains(output), session.canAddOutput(output) {
            session.addOutput(output)
        }
        if session.canSetSessionPreset(.hd1280x720) {
            session.sessionPreset = .hd1280x720
        }
        return true
    }

    func captureOutput(_ output: AVCaptureOutput, didOutput sampleBuffer: CMSampleBuffer, from connection: AVCaptureConnection) {
        guard let pixelBuffer = CMSampleBufferGetImageBuffer(sampleBuffer) else { return }
        handler?(pixelBuffer, CMSampleBufferGetPresentationTimeStamp(sampleBuffer).seconds)
    }
}

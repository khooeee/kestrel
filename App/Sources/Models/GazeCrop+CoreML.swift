import CoreML
import CoreVideo
import KestrelCore

extension GazeCrop {
    /// Fills a contiguous 1 × 3 × size × size float input on the camera queue.
    func read(_ frame: CVPixelBuffer, into array: MLMultiArray) -> Bool {
        guard CVPixelBufferGetPixelFormatType(frame) == kCVPixelFormatType_32BGRA,
              CVPixelBufferLockBaseAddress(frame, .readOnly) == kCVReturnSuccess else { return false }
        defer { CVPixelBufferUnlockBaseAddress(frame, .readOnly) }
        guard let base = CVPixelBufferGetBaseAddress(frame) else { return false }
        let bytes = UnsafeRawBufferPointer(start: base, count: CVPixelBufferGetDataSize(frame))
        return array.withUnsafeMutableBufferPointer(ofType: Float.self) { buffer, _ in
            sample(bgra: bytes, width: CVPixelBufferGetWidth(frame), height: CVPixelBufferGetHeight(frame),
                   bytesPerRow: CVPixelBufferGetBytesPerRow(frame), into: buffer)
        }
    }
}

import CoreVideo
import KestrelCore

/// Replaces Vision's rough eye outlines and pupils with the iris model's.
///
/// Vision's eye corners only place each crop; the model then finds the eyelids
/// and iris inside it. If the model is missing or either eye fails, the face
/// keeps Vision's eyes.
///
/// Used only on the camera queue.
final class IrisRefiner: @unchecked Sendable {
    /// Loaded on the first frame, so the camera queue pays for it, not launch.
    private lazy var landmarker = IrisLandmarker()

    func refine(_ face: FaceSnapshot, in pixelBuffer: CVPixelBuffer) -> FaceSnapshot {
        guard let landmarker,
              CVPixelBufferGetPixelFormatType(pixelBuffer) == kCVPixelFormatType_32BGRA,
              let leftX = face.leftEye.outlineBounds?.midX,
              let rightX = face.rightEye.outlineBounds?.midX
        else { return face }

        CVPixelBufferLockBaseAddress(pixelBuffer, .readOnly)
        defer { CVPixelBufferUnlockBaseAddress(pixelBuffer, .readOnly) }
        guard let base = CVPixelBufferGetBaseAddress(pixelBuffer) else { return face }
        let width = CVPixelBufferGetWidth(pixelBuffer)
        let height = CVPixelBufferGetHeight(pixelBuffer)
        let bytesPerRow = CVPixelBufferGetBytesPerRow(pixelBuffer)

        // The model expects the eye that appears on the image's left; the other is flipped.
        func refined(_ eye: EyeSnapshot, flipped: Bool) -> EyeSnapshot? {
            guard let corners = eye.corners,
                  let crop = EyeCrop(leftCorner: corners.left, rightCorner: corners.right, flipped: flipped),
                  let output = landmarker.landmarks(fill: { input in
                      EyeCropSampler.sample(bgra: base, bytesPerRow: bytesPerRow, width: width, height: height, crop: crop, into: input)
                  })
            else { return nil }
            return IrisModelOutput.eye(contour: output.contour, iris: output.iris, crop: crop)
        }

        let leftIsOnImageLeft = leftX <= rightX
        guard let left = refined(face.leftEye, flipped: !leftIsOnImageLeft),
              let right = refined(face.rightEye, flipped: leftIsOnImageLeft)
        else { return face }
        var result = face
        result.leftEye = left
        result.rightEye = right
        result.pupilSource = .irisModel
        return result
    }
}

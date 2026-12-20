import CoreVideo
import KestrelCore
import Vision

/// Finds the largest face in a camera frame with Apple's Vision framework and
/// reads its eyes, pupils and head angle.
enum FaceDetector {
    static func detect(in pixelBuffer: CVPixelBuffer) -> FaceSnapshot? {
        let request = VNDetectFaceLandmarksRequest()
        let handler = VNImageRequestHandler(cvPixelBuffer: pixelBuffer, orientation: .up)
        do {
            try handler.perform([request])
        } catch {
            return nil
        }
        guard let face = request.results?.max(by: { area($0) < area($1) }),
              let landmarks = face.landmarks
        else { return nil }

        let imageSize = CGSize(width: CVPixelBufferGetWidth(pixelBuffer), height: CVPixelBufferGetHeight(pixelBuffer))
        let box = FaceBox(normalizedBounds: face.boundingBox, imageSize: imageSize)
        return FaceSnapshot(
            imageSize: imageSize,
            bounds: box.pixelBounds,
            leftEye: eye(landmarks.leftEye, pupil: landmarks.leftPupil, in: box),
            rightEye: eye(landmarks.rightEye, pupil: landmarks.rightPupil, in: box),
            headPose: HeadPose(roll: face.roll?.doubleValue, yaw: face.yaw?.doubleValue, pitch: face.pitch?.doubleValue)
        )
    }

    private static func eye(_ outline: VNFaceLandmarkRegion2D?, pupil: VNFaceLandmarkRegion2D?, in box: FaceBox) -> EyeSnapshot {
        EyeSnapshot(
            outline: (outline?.normalizedPoints ?? []).map(box.imagePoint(fromFacePoint:)),
            pupil: pupil?.normalizedPoints.first.map(box.imagePoint(fromFacePoint:))
        )
    }

    private static func area(_ face: VNFaceObservation) -> CGFloat {
        face.boundingBox.width * face.boundingBox.height
    }
}

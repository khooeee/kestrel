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
            headPose: HeadPose(roll: face.roll?.doubleValue, yaw: face.yaw?.doubleValue, pitch: face.pitch?.doubleValue),
            noseBase: midpoint(landmarks.nose, in: box),
            mouthCenter: midpoint(landmarks.outerLips, in: box)
        )
    }

    /// The widest pair approximates the nose wings or the two lip corners.
    private static func midpoint(_ region: VNFaceLandmarkRegion2D?, in box: FaceBox) -> CGPoint? {
        guard let points = region?.normalizedPoints,
              let left = points.min(by: { $0.x < $1.x }),
              let right = points.max(by: { $0.x < $1.x }), right.x > left.x else { return nil }
        return box.imagePoint(fromFacePoint: CGPoint(x: (left.x + right.x) / 2, y: (left.y + right.y) / 2))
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

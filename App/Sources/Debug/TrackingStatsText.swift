import Foundation
import KestrelCore

/// The readouts under the debug picture: frame rate, which detector found the
/// pupils, head angle, and where each pupil sits in its eye.
enum TrackingStatsText {
    static func make(frame: TrackingFrame, fps: Double) -> String {
        let rate = "\(Int(fps.rounded())) fps"
        guard let face = frame.face else { return "\(rate)   No face found" }
        let pose = face.headPose
        return """
        \(rate)   Face found   Pupils from \(frame.model.title)\(frame.features == nil ? " (no reading)" : "")
        Head    yaw \(degrees(pose.yaw))   pitch \(degrees(pose.pitch))   roll \(degrees(pose.roll))
        Left    \(eye(face.leftEye))
        Right   \(eye(face.rightEye))
        """
    }

    private static func degrees(_ radians: Double?) -> String {
        guard let radians else { return "   —" }
        return String(format: "%+4.0f°", radians * 180 / .pi)
    }

    private static func eye(_ eye: EyeSnapshot) -> String {
        let pupil = eye.pupilOffset.map { String(format: "pupil x %+.2f  y %+.2f", $0.x, $0.y) } ?? "pupil not found      "
        let open = eye.openness.map { String(format: "open %.2f", $0) } ?? "open —"
        return "\(pupil)   \(open)"
    }
}

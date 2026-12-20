import CoreGraphics

/// Reads the iris model's outputs into an `EyeSnapshot` in image pixels.
///
/// The model reports 71 eye and brow points and 5 iris points, each as x, y, z
/// in crop pixels. Points 0 to 8 trace one eyelid from corner to corner and
/// points 9 to 15 the other lid. The rest surround the eye. The first iris point is
/// its center.
public enum IrisModelOutput {
    public static let contourCount = 213
    public static let irisCount = 15

    /// The eye opening, in order around the outline, with the iris center as the pupil.
    /// Nil when the arrays are too short.
    public static func eye(contour: [Float], iris: [Float], crop: EyeCrop) -> EyeSnapshot? {
        guard contour.count >= contourCount, iris.count >= irisCount else { return nil }
        func point(_ values: [Float], _ index: Int) -> CGPoint {
            crop.imagePoint(fromModelPoint: CGPoint(x: Double(values[index * 3]), y: Double(values[index * 3 + 1])))
        }
        let order = Array(0...8) + Array((9...15).reversed())
        return EyeSnapshot(outline: order.map { point(contour, $0) }, pupil: point(iris, 0))
    }
}

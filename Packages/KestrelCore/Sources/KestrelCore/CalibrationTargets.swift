import CoreGraphics

/// Where calibration dots appear, as fractions of the screen with the origin
/// at the bottom left.
public enum CalibrationTargets {
    /// Nine dots in a 3 × 3 grid, inset from the edges by `margin`. The center
    /// comes first, then the rest in a loop so the eyes never cross the screen.
    public static func grid(margin: Double = 0.1) -> [CGPoint] {
        let low = margin, mid = 0.5, high = 1 - margin
        return [
            CGPoint(x: mid, y: mid),
            CGPoint(x: low, y: high), CGPoint(x: mid, y: high), CGPoint(x: high, y: high),
            CGPoint(x: high, y: mid),
            CGPoint(x: high, y: low), CGPoint(x: mid, y: low), CGPoint(x: low, y: low),
            CGPoint(x: low, y: mid),
        ]
    }

    /// Four check dots between the grid dots. They aren't used for fitting, so
    /// the error measured on them is honest.
    public static func checks(inset: Double = 0.3) -> [CGPoint] {
        let low = inset, high = 1 - inset
        return [
            CGPoint(x: low, y: high), CGPoint(x: high, y: high),
            CGPoint(x: high, y: low), CGPoint(x: low, y: low),
        ]
    }
}

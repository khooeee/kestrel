import CoreGraphics

/// One check dot: where it was and where the fitted model thought you looked.
/// Both are fractions of the screen, origin bottom-left.
public struct CalibrationCheck: Sendable, Equatable {
    public var target: CGPoint
    public var estimate: CGPoint

    public init(target: CGPoint, estimate: CGPoint) {
        self.target = target
        self.estimate = estimate
    }

    /// Distance from target to estimate on a screen of `size`, in the units of `size`.
    public func error(on size: CGSize) -> Double {
        let dx = (estimate.x - target.x) * size.width
        let dy = (estimate.y - target.y) * size.height
        return (dx * dx + dy * dy).squareRoot()
    }
}

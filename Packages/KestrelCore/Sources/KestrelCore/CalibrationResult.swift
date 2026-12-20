import CoreGraphics

/// A finished calibration: the fitted model and how it did on the check dots.
public struct CalibrationResult: Sendable, Equatable {
    public var model: PolynomialGazeModel
    public var checks: [CalibrationCheck]

    public init(model: PolynomialGazeModel, checks: [CalibrationCheck]) {
        self.model = model
        self.checks = checks
    }

    /// Average check-dot error on a screen of `size`, in the units of `size`.
    /// Pass the screen's size in millimeters to get millimeters.
    public func meanError(on size: CGSize) -> Double {
        guard !checks.isEmpty else { return 0 }
        return checks.reduce(0) { $0 + $1.error(on: size) } / Double(checks.count)
    }
}

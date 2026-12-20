import CoreGraphics

/// Maps eye measurements to a point on screen with a second-order polynomial
/// fitted to calibration dots.
///
/// Screen points are fractions of the screen, origin bottom-left. Six terms
/// per axis (constant, x, y, xy, x², y²) fit nine dots without overfitting.
public struct PolynomialGazeModel: Sendable, Equatable, Codable {
    /// Average features during calibration, subtracted before fitting.
    public var center: GazeFeatures
    /// Spread of the features during calibration, divided out before fitting.
    public var spread: GazeFeatures
    public var xWeights: [Double]
    public var yWeights: [Double]

    /// A light penalty on large weights, which keeps a noisy dot from bending the fit.
    static let ridge = 1e-3

    public init(center: GazeFeatures, spread: GazeFeatures, xWeights: [Double], yWeights: [Double]) {
        self.center = center
        self.spread = spread
        self.xWeights = xWeights
        self.yWeights = yWeights
    }

    /// Fits a model, or returns nil with fewer than six dots or features that
    /// barely moved.
    public static func fit(features: [GazeFeatures], targets: [CGPoint]) -> PolynomialGazeModel? {
        guard features.count == targets.count, features.count >= 6 else { return nil }
        let center = GazeFeatures(x: mean(features.map(\.x)), y: mean(features.map(\.y)))
        let spread = GazeFeatures(
            x: standardDeviation(features.map(\.x), around: center.x),
            y: standardDeviation(features.map(\.y), around: center.y)
        )
        guard spread.x > 1e-9, spread.y > 1e-9 else { return nil }

        let rows = features.map { terms(($0.x - center.x) / spread.x, ($0.y - center.y) / spread.y) }
        guard let xWeights = ridgeFit(rows, targets.map { Double($0.x) }),
              let yWeights = ridgeFit(rows, targets.map { Double($0.y) })
        else { return nil }
        return PolynomialGazeModel(center: center, spread: spread, xWeights: xWeights, yWeights: yWeights)
    }

    /// The screen point, as fractions of the screen, for `features`.
    public func predict(_ features: GazeFeatures) -> CGPoint {
        let row = Self.terms((features.x - center.x) / spread.x, (features.y - center.y) / spread.y)
        return CGPoint(x: dot(row, xWeights), y: dot(row, yWeights))
    }

    static func terms(_ x: Double, _ y: Double) -> [Double] {
        [1, x, y, x * y, x * x, y * y]
    }

    /// Least squares with a ridge penalty on every weight but the constant.
    private static func ridgeFit(_ rows: [[Double]], _ targets: [Double]) -> [Double]? {
        let n = rows[0].count
        var normal = [[Double]](repeating: [Double](repeating: 0, count: n), count: n)
        var right = [Double](repeating: 0, count: n)
        for (row, target) in zip(rows, targets) {
            for i in 0..<n {
                right[i] += row[i] * target
                for j in 0..<n {
                    normal[i][j] += row[i] * row[j]
                }
            }
        }
        for i in 1..<n {
            normal[i][i] += ridge
        }
        return LinearSystem.solve(normal, right)
    }

    private static func mean(_ values: [Double]) -> Double {
        values.reduce(0, +) / Double(values.count)
    }

    private static func standardDeviation(_ values: [Double], around mean: Double) -> Double {
        (values.reduce(0) { $0 + ($1 - mean) * ($1 - mean) } / Double(values.count)).squareRoot()
    }

    private func dot(_ a: [Double], _ b: [Double]) -> Double {
        zip(a, b).reduce(0) { $0 + $1.0 * $1.1 }
    }
}

import Foundation

/// Smooths a noisy signal without making it lag: heavy smoothing while the
/// value holds roughly still, light smoothing while it moves fast.
///
/// This is the 1€ filter (Casiez, Roussel and Vogel, CHI 2012). `minCutoff`
/// in hertz sets the smoothing at rest; lower is steadier. `beta` sets how
/// quickly the smoothing lets go as speed rises; higher lags less.
public struct OneEuroFilter: Sendable {
    public var minCutoff: Double
    public var beta: Double
    public var derivativeCutoff: Double

    private var lastTime: TimeInterval?
    private var value = 0.0
    private var derivative = 0.0

    public init(minCutoff: Double, beta: Double, derivativeCutoff: Double = 1) {
        self.minCutoff = minCutoff
        self.beta = beta
        self.derivativeCutoff = derivativeCutoff
    }

    /// Filters `raw` measured at `time` seconds. A time earlier than the last
    /// one, such as after switching cameras, starts over.
    public mutating func filter(_ raw: Double, at time: TimeInterval) -> Double {
        guard let lastTime, time >= lastTime else {
            reset(to: raw, at: time)
            return raw
        }
        let elapsed = time - lastTime
        guard elapsed > 0 else { return value }

        let rawDerivative = (raw - value) / elapsed
        derivative += Self.alpha(cutoff: derivativeCutoff, elapsed: elapsed) * (rawDerivative - derivative)
        let cutoff = minCutoff + beta * abs(derivative)
        value += Self.alpha(cutoff: cutoff, elapsed: elapsed) * (raw - value)
        self.lastTime = time
        return value
    }

    private mutating func reset(to raw: Double, at time: TimeInterval) {
        lastTime = time
        value = raw
        derivative = 0
    }

    private static func alpha(cutoff: Double, elapsed: TimeInterval) -> Double {
        let timeConstant = 1 / (2 * Double.pi * cutoff)
        return 1 / (1 + timeConstant / elapsed)
    }
}

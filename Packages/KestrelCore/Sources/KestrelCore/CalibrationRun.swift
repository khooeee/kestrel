import CoreGraphics
import Foundation

/// Steps through the calibration dots as camera frames arrive, and fits the
/// model once every dot has enough samples.
///
/// Each dot first waits `settle` seconds for the eyes to land on it, then
/// collects samples for at least `collect` seconds. A dot stays up until it has
/// `minimumSamples` frames with the eyes visible, so a lost face pauses the run
/// instead of spoiling it. Each dot's samples are reduced to their median,
/// which ignores stray frames.
public struct CalibrationRun: Sendable {
    public struct Timing: Sendable {
        public var settle: TimeInterval = 0.7
        public var collect: TimeInterval = 0.8
        public var minimumSamples = 8

        public init() {}
    }

    public enum Step: Sendable, Equatable {
        /// Show the dot at `target`. `progress` runs 0 to 1 while samples are collected.
        case dot(target: CGPoint, progress: Double, number: Int, of: Int)
        case finished
    }

    private let targets: [CGPoint]
    private let fitCount: Int
    private let timing: Timing
    private var index = 0
    private var dotStart: TimeInterval?
    private var samples: [GazeFeatures] = []
    private var medians: [GazeFeatures] = []

    public init(
        grid: [CGPoint] = CalibrationTargets.grid(),
        checks: [CGPoint] = CalibrationTargets.checks(),
        timing: Timing = Timing()
    ) {
        targets = grid + checks
        fitCount = grid.count
        self.timing = timing
    }

    /// Feeds one camera frame and returns what to show. `features` is nil when
    /// the eyes weren't visible in that frame.
    public mutating func update(time: TimeInterval, features: GazeFeatures?) -> Step {
        guard index < targets.count else { return .finished }
        let start = dotStart ?? time
        dotStart = start
        let collecting = time - start - timing.settle
        if collecting >= 0, let features {
            samples.append(features)
        }

        let timeProgress = max(0, collecting) / timing.collect
        let sampleProgress = Double(samples.count) / Double(timing.minimumSamples)
        if timeProgress >= 1, sampleProgress >= 1 {
            finishDot()
            guard index < targets.count else { return .finished }
            return .dot(target: targets[index], progress: 0, number: index + 1, of: targets.count)
        }
        let progress = min(1, timeProgress, sampleProgress)
        return .dot(target: targets[index], progress: progress, number: index + 1, of: targets.count)
    }

    /// The fitted model and its check-dot errors, once every dot is done.
    /// Nil before then, or when the eye measurements barely moved.
    public func result() -> CalibrationResult? {
        guard medians.count == targets.count,
              let model = PolynomialGazeModel.fit(
                  features: Array(medians[..<fitCount]),
                  targets: Array(targets[..<fitCount])
              )
        else { return nil }
        let checks = zip(targets[fitCount...], medians[fitCount...]).map { target, features in
            CalibrationCheck(target: target, estimate: model.predict(features))
        }
        return CalibrationResult(model: model, checks: checks)
    }

    private mutating func finishDot() {
        medians.append(GazeFeatures(
            x: samples.map(\.x).median ?? 0,
            y: samples.map(\.y).median ?? 0
        ))
        samples = []
        dotStart = nil
        index += 1
    }
}

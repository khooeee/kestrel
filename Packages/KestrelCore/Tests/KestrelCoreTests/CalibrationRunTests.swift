import CoreGraphics
import Foundation
import Testing
@testable import KestrelCore

struct CalibrationRunTests {
    /// Eye features that a perfectly linear eye would produce looking at `target`.
    func features(for target: CGPoint) -> GazeFeatures {
        GazeFeatures(x: (target.x - 0.5) * 0.3, y: (target.y - 0.5) * 0.2)
    }

    /// Feeds 30 fps frames until the run finishes, looking straight at each dot.
    /// Returns the last step and how many seconds it took.
    func runToEnd(_ run: inout CalibrationRun, eyesVisible: (TimeInterval) -> Bool = { _ in true }) -> (CalibrationRun.Step, TimeInterval) {
        var time = 0.0
        var step = run.update(time: time, features: nil)
        while case let .dot(target, _, _, _) = step, time < 120 {
            time += 1.0 / 30
            step = run.update(time: time, features: eyesVisible(time) ? features(for: target) : nil)
        }
        return (step, time)
    }

    @Test func showsEveryDotThenFinishes() {
        var run = CalibrationRun()
        var seen: [CGPoint] = []
        var time = 0.0
        var step = run.update(time: time, features: nil)
        while case let .dot(target, _, number, total) = step {
            #expect(total == 13)
            if seen.last != target { seen.append(target) }
            #expect(number == seen.count)
            time += 1.0 / 30
            step = run.update(time: time, features: features(for: target))
        }
        #expect(seen == CalibrationTargets.grid() + CalibrationTargets.checks())
        // 13 dots of 1.5 seconds each, plus a frame or two per dot.
        #expect(time >= 19.5 && time < 21)
    }

    @Test func progressHoldsAtZeroWhileTheEyesSettle() {
        var run = CalibrationRun()
        _ = run.update(time: 0, features: nil)
        #expect(run.update(time: 0.5, features: GazeFeatures(x: 0, y: 0)) == .dot(target: CGPoint(x: 0.5, y: 0.5), progress: 0, number: 1, of: 13))
    }

    @Test func aLostFaceHoldsTheDot() {
        var run = CalibrationRun()
        // The eyes vanish for the first five seconds.
        let (step, time) = runToEnd(&run) { $0 > 5 }
        #expect(step == .finished)
        #expect(time > 19.5 + 4)
    }

    @Test func fitsAModelThatPassesTheChecks() throws {
        var run = CalibrationRun()
        #expect(run.result() == nil)
        _ = runToEnd(&run)
        let result = try #require(run.result())
        #expect(result.checks.count == 4)
        #expect(result.meanError(on: CGSize(width: 1, height: 1)) < 0.001)
    }

    @Test func eyesThatNeverMoveGiveNoResult() {
        var run = CalibrationRun()
        var time = 0.0
        while case .dot = run.update(time: time, features: GazeFeatures(x: 0.1, y: 0.1)) {
            time += 1.0 / 30
        }
        #expect(run.result() == nil)
    }
}

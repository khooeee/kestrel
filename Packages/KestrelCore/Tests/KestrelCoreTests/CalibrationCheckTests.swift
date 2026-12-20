import CoreGraphics
import Testing
@testable import KestrelCore

struct CalibrationCheckTests {
    @Test func errorUsesTheScreenSize() {
        // 0.1 of a 300 mm wide screen across, 0.1 of a 200 mm tall one up: 30 and 20 mm.
        let check = CalibrationCheck(target: CGPoint(x: 0.5, y: 0.5), estimate: CGPoint(x: 0.6, y: 0.6))
        let error = check.error(on: CGSize(width: 300, height: 200))
        #expect(abs(error - (900.0 + 400).squareRoot()) < 1e-9)
    }

    @Test func meanErrorAveragesTheChecks() throws {
        let model = PolynomialGazeModel(center: GazeFeatures(x: 0, y: 0), spread: GazeFeatures(x: 1, y: 1), xWeights: [], yWeights: [])
        let result = CalibrationResult(model: model, checks: [
            CalibrationCheck(target: .zero, estimate: CGPoint(x: 0.1, y: 0)),
            CalibrationCheck(target: .zero, estimate: CGPoint(x: 0, y: 0.3)),
        ])
        #expect(abs(result.meanError(on: CGSize(width: 100, height: 100)) - 20) < 1e-9)
    }

    @Test func medianHandlesOddAndEvenCounts() {
        #expect([3.0, 1, 2].median == 2)
        #expect([4.0, 1, 3, 2].median == 2.5)
        #expect([Double]().median == nil)
    }
}

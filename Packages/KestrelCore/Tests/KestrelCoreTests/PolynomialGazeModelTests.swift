import CoreGraphics
import Foundation
import Testing
@testable import KestrelCore

struct PolynomialGazeModelTests {
    /// A made-up eye-to-screen mapping with a little curve in it.
    func screenPoint(_ f: GazeFeatures) -> CGPoint {
        CGPoint(x: 0.5 + 2 * f.x + 3 * f.x * f.x, y: 0.5 + 4 * f.y - f.x * f.y)
    }

    /// Features on a 3 × 3 grid, like the calibration dots produce.
    var gridFeatures: [GazeFeatures] {
        [-0.15, 0, 0.15].flatMap { x in [-0.08, 0, 0.08].map { y in GazeFeatures(x: x, y: y) } }
    }

    @Test func recoversAPolynomialMapping() throws {
        let features = gridFeatures
        let model = try #require(PolynomialGazeModel.fit(features: features, targets: features.map(screenPoint)))
        let probe = GazeFeatures(x: 0.07, y: -0.03)
        let predicted = model.predict(probe)
        let expected = screenPoint(probe)
        #expect(abs(predicted.x - expected.x) < 0.01)
        #expect(abs(predicted.y - expected.y) < 0.01)
    }

    @Test func needsAtLeastSixDots() {
        let features = Array(gridFeatures.prefix(5))
        #expect(PolynomialGazeModel.fit(features: features, targets: features.map(screenPoint)) == nil)
    }

    @Test func refusesFeaturesThatNeverMoved() {
        let features = Array(repeating: GazeFeatures(x: 0.1, y: 0.1), count: 9)
        let targets = CalibrationTargets.grid()
        #expect(PolynomialGazeModel.fit(features: features, targets: targets) == nil)
    }

    @Test func survivesASaveAndLoad() throws {
        let features = gridFeatures
        let model = try #require(PolynomialGazeModel.fit(features: features, targets: features.map(screenPoint)))
        let data = try JSONEncoder().encode(model)
        #expect(try JSONDecoder().decode(PolynomialGazeModel.self, from: data) == model)
    }
}

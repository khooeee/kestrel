import CoreGraphics
import Foundation
import Testing
@testable import KestrelCore

struct OneEuroFilterTests {
    @Test func firstValuePassesThrough() {
        var filter = OneEuroFilter(minCutoff: 1, beta: 0)
        #expect(filter.filter(42, at: 0) == 42)
    }

    @Test func steadyInputStaysSteady() {
        var filter = OneEuroFilter(minCutoff: 1, beta: 0.01)
        var output = 0.0
        for frame in 0..<60 {
            output = filter.filter(10, at: Double(frame) / 30)
        }
        #expect(output == 10)
    }

    @Test func aJumpIsApproachedGradually() {
        var filter = OneEuroFilter(minCutoff: 1, beta: 0)
        _ = filter.filter(0, at: 0)
        let first = filter.filter(100, at: 1.0 / 30)
        let second = filter.filter(100, at: 2.0 / 30)
        #expect(first > 0 && first < 100)
        #expect(second > first && second < 100)
    }

    @Test func speedReducesLag() {
        var still = OneEuroFilter(minCutoff: 1, beta: 0)
        var quick = OneEuroFilter(minCutoff: 1, beta: 0.05)
        var stillOutput = 0.0, quickOutput = 0.0
        for frame in 0...6 {
            let time = Double(frame) / 30
            let value = frame == 0 ? 0.0 : 500
            stillOutput = still.filter(value, at: time)
            quickOutput = quick.filter(value, at: time)
        }
        #expect(quickOutput > stillOutput)
    }

    @Test func timeGoingBackwardsStartsOver() {
        var filter = OneEuroFilter(minCutoff: 1, beta: 0)
        _ = filter.filter(0, at: 10)
        #expect(filter.filter(7, at: 1) == 7)
    }

    @Test func pointFilterSmoothsBothAxes() {
        var filter = OneEuroPointFilter(minCutoff: 1, beta: 0)
        _ = filter.filter(.zero, at: 0)
        let point = filter.filter(CGPoint(x: 100, y: -100), at: 1.0 / 30)
        #expect(point.x > 0 && point.x < 100)
        #expect(point.y < 0 && point.y > -100)
    }
}

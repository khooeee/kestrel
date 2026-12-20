import CoreGraphics
import Foundation
import Testing
@testable import KestrelCore

struct GazeSteadierTests {
    let frame = 1.0 / 30

    func anchored(at point: CGPoint = CGPoint(x: 500, y: 500)) -> GazeSteadier {
        var steadier = GazeSteadier()
        steadier.anchor(at: point)
        return steadier
    }

    @Test func withoutAnAnchorTheFirstGazeMovesTheCursor() {
        var steadier = GazeSteadier()
        #expect(steadier.update(gaze: CGPoint(x: 10, y: 20), at: 0) == CGPoint(x: 10, y: 20))
    }

    @Test func smallWanderingKeepsTheCursorStill() {
        var steadier = anchored()
        for (index, dx) in [30.0, -40, 50, -20, 60].enumerated() {
            #expect(steadier.update(gaze: CGPoint(x: 500 + dx, y: 500), at: Double(index) * frame) == nil)
        }
        #expect(steadier.state == .holding)
    }

    @Test func aBigGlanceMovesTheCursorThere() {
        var steadier = anchored()
        let target = CGPoint(x: 900, y: 300)
        #expect(steadier.update(gaze: target, at: 0) == target)
        #expect(steadier.state == .moving)
    }

    @Test func theCursorHoldsAgainOnceGazeSettles() {
        var steadier = anchored()
        _ = steadier.update(gaze: CGPoint(x: 900, y: 500), at: 0)
        // Gaze creeps 2 points a frame (60 points per second) for a quarter second.
        var time = 0.0
        var x = 900.0
        var moves = 0
        while time < 0.25 {
            time += frame
            x += 2
            if steadier.update(gaze: CGPoint(x: x, y: 500), at: time) != nil { moves += 1 }
        }
        // It follows for the 0.15 second settle time, then stops.
        #expect(moves >= 4 && moves <= 6)
        #expect(steadier.state == .holding)
        // Now small wander is ignored around where it landed.
        #expect(steadier.update(gaze: CGPoint(x: x + 40, y: 500), at: time + frame) == nil)
    }

    @Test func fastGazeKeepsTheCursorMoving() {
        var steadier = anchored()
        var time = 0.0
        for step in 1...10 {
            time += frame
            // 30 points a frame is 900 points per second.
            _ = steadier.update(gaze: CGPoint(x: 600 + Double(step) * 30, y: 500), at: time)
        }
        #expect(steadier.state == .moving)
    }

    @Test func anchoringHoldsWhereTheHandLeftTheCursor() {
        var steadier = anchored()
        _ = steadier.update(gaze: CGPoint(x: 900, y: 500), at: 0)
        steadier.anchor(at: CGPoint(x: 100, y: 100))
        #expect(steadier.state == .holding)
        #expect(steadier.cursor == CGPoint(x: 100, y: 100))
        #expect(steadier.update(gaze: CGPoint(x: 150, y: 100), at: frame) == nil)
    }
}

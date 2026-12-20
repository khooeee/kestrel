import Foundation
import Testing
@testable import KestrelCore

struct FrameRateMeterTests {
    @Test func firstFrameReportsZero() {
        var meter = FrameRateMeter()
        #expect(meter.record(10) == 0)
    }

    @Test func steadyFramesReportTheirRate() {
        var meter = FrameRateMeter()
        var rate = 0.0
        for frame in 0...60 {
            rate = meter.record(Double(frame) / 30)
        }
        #expect(abs(rate - 30) < 0.01)
    }

    @Test func oldFramesLeaveTheWindow() {
        var meter = FrameRateMeter(window: 1)
        for frame in 0...30 {
            _ = meter.record(Double(frame) / 30)
        }
        // Slows to 10 fps for two seconds; only the slow frames should count.
        var rate = 0.0
        for frame in 1...20 {
            rate = meter.record(1 + Double(frame) / 10)
        }
        #expect(abs(rate - 10) < 0.01)
    }

    @Test func timeGoingBackwardsStartsOver() {
        var meter = FrameRateMeter()
        _ = meter.record(100)
        _ = meter.record(100.1)
        #expect(meter.record(5) == 0)
    }
}

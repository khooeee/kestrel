import CoreGraphics
import Foundation
import Testing
@testable import KestrelCore

struct EyeSnapshotTests {
    /// An eye opening 40 pixels wide and 10 tall, centered on (100, 50).
    let outline = [
        CGPoint(x: 80, y: 50), CGPoint(x: 100, y: 55),
        CGPoint(x: 120, y: 50), CGPoint(x: 100, y: 45),
    ]

    @Test func boundsCoverTheOutline() {
        let eye = EyeSnapshot(outline: outline, pupil: nil)
        #expect(eye.outlineBounds == CGRect(x: 80, y: 45, width: 40, height: 10))
    }

    @Test func cornersAreTheLeftmostAndRightmostPoints() {
        let corners = EyeSnapshot(outline: outline, pupil: nil).corners
        #expect(corners?.left == CGPoint(x: 80, y: 50))
        #expect(corners?.right == CGPoint(x: 120, y: 50))
    }

    @Test func centeredPupilHasZeroOffset() {
        let eye = EyeSnapshot(outline: outline, pupil: CGPoint(x: 100, y: 50))
        #expect(eye.pupilOffset == .zero)
    }

    @Test func offsetIsMeasuredInEyeWidths() {
        let right = EyeSnapshot(outline: outline, pupil: CGPoint(x: 120, y: 50))
        let up = EyeSnapshot(outline: outline, pupil: CGPoint(x: 100, y: 54))
        #expect(right.pupilOffset == CGPoint(x: 0.5, y: 0))
        #expect(up.pupilOffset == CGPoint(x: 0, y: 0.1))
    }

    @Test func headTiltDoesNotChangeTheOffset() {
        // The same eye rotated 30°: corners 40 pixels apart along the tilt.
        let angle = Double.pi / 6
        let axis = CGPoint(x: cos(angle), y: sin(angle))
        let up = CGPoint(x: -axis.y, y: axis.x)
        let center = CGPoint(x: 100, y: 50)
        let tilted = [
            CGPoint(x: center.x - 20 * axis.x, y: center.y - 20 * axis.y),
            CGPoint(x: center.x + 20 * axis.x, y: center.y + 20 * axis.y),
        ]
        let pupil = CGPoint(x: center.x + 4 * up.x, y: center.y + 4 * up.y)
        let offset = EyeSnapshot(outline: tilted, pupil: pupil).pupilOffset
        #expect(abs((offset?.x ?? 1) - 0) < 1e-9)
        #expect(abs((offset?.y ?? 0) - 0.1) < 1e-9)
    }

    @Test func pupilOffsetNeedsAPupilAndTwoCorners() {
        #expect(EyeSnapshot(outline: outline, pupil: nil).pupilOffset == nil)
        #expect(EyeSnapshot(outline: [], pupil: CGPoint(x: 1, y: 1)).pupilOffset == nil)
        #expect(EyeSnapshot(outline: [CGPoint(x: 5, y: 5)], pupil: CGPoint(x: 5, y: 5)).pupilOffset == nil)
    }

    @Test func opennessIsHeightOverWidth() {
        #expect(EyeSnapshot(outline: outline, pupil: nil).openness == 0.25)
        #expect(EyeSnapshot(outline: [], pupil: nil).openness == nil)
    }
}

import CoreGraphics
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

    @Test func centeredPupilHasZeroOffset() {
        let eye = EyeSnapshot(outline: outline, pupil: CGPoint(x: 100, y: 50))
        #expect(eye.pupilOffset == .zero)
    }

    @Test func pupilAtEdgesReachesOne() {
        let right = EyeSnapshot(outline: outline, pupil: CGPoint(x: 120, y: 50))
        let top = EyeSnapshot(outline: outline, pupil: CGPoint(x: 100, y: 55))
        #expect(right.pupilOffset == CGPoint(x: 1, y: 0))
        #expect(top.pupilOffset == CGPoint(x: 0, y: 1))
    }

    @Test func pupilOffsetNeedsAPupilAndAnOpening() {
        #expect(EyeSnapshot(outline: outline, pupil: nil).pupilOffset == nil)
        #expect(EyeSnapshot(outline: [], pupil: CGPoint(x: 1, y: 1)).pupilOffset == nil)
        let flat = [CGPoint(x: 80, y: 50), CGPoint(x: 120, y: 50)]
        #expect(EyeSnapshot(outline: flat, pupil: CGPoint(x: 100, y: 50)).pupilOffset == nil)
    }

    @Test func opennessIsHeightOverWidth() {
        #expect(EyeSnapshot(outline: outline, pupil: nil).openness == 0.25)
        #expect(EyeSnapshot(outline: [], pupil: nil).openness == nil)
    }
}

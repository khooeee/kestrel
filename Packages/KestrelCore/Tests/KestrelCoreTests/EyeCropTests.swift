import CoreGraphics
import Foundation
import Testing
@testable import KestrelCore

struct EyeCropTests {
    func close(_ a: CGPoint, _ b: CGPoint) -> Bool {
        hypot(a.x - b.x, a.y - b.y) < 1e-6
    }

    /// Half the corner distance in crop pixels: 64 / 2.3 / 2.
    let halfEye = EyeCrop.size / EyeCrop.scale / 2

    @Test func centersTheEyeAndLevelsTheCorners() throws {
        let crop = try #require(EyeCrop(leftCorner: CGPoint(x: 100, y: 200), rightCorner: CGPoint(x: 140, y: 200), flipped: false))
        #expect(crop.side == 40 * 2.3)
        #expect(close(CGPoint(x: 120, y: 200).applying(crop.imageToCrop), CGPoint(x: 32, y: 32)))
        #expect(close(CGPoint(x: 100, y: 200).applying(crop.imageToCrop), CGPoint(x: 32 - halfEye, y: 32)))
        #expect(close(CGPoint(x: 140, y: 200).applying(crop.imageToCrop), CGPoint(x: 32 + halfEye, y: 32)))
    }

    @Test func aTiltedEyeComesOutLevel() throws {
        let crop = try #require(EyeCrop(leftCorner: CGPoint(x: 100, y: 100), rightCorner: CGPoint(x: 130, y: 140), flipped: false))
        let right = CGPoint(x: 130, y: 140).applying(crop.imageToCrop)
        #expect(abs(right.y - 32) < 1e-6)
        #expect(right.x > 32)
    }

    @Test func flippingSwapsTheCorners() throws {
        let crop = try #require(EyeCrop(leftCorner: CGPoint(x: 100, y: 200), rightCorner: CGPoint(x: 140, y: 200), flipped: true))
        #expect(close(CGPoint(x: 100, y: 200).applying(crop.imageToCrop), CGPoint(x: 32 + halfEye, y: 32)))
    }

    @Test func modelPointsUseATopLeftOrigin() throws {
        let crop = try #require(EyeCrop(leftCorner: CGPoint(x: 100, y: 200), rightCorner: CGPoint(x: 140, y: 200), flipped: false))
        // The crop's top-left corner is up and to the left of the eye in the image.
        let topLeft = crop.imagePoint(fromModelPoint: .zero)
        #expect(close(topLeft, CGPoint(x: 120 - crop.side / 2, y: 200 + crop.side / 2)))
        #expect(close(crop.imagePoint(fromModelPoint: CGPoint(x: 32, y: 32)), CGPoint(x: 120, y: 200)))
    }

    @Test func coincidingCornersHaveNoCrop() {
        #expect(EyeCrop(leftCorner: CGPoint(x: 5, y: 5), rightCorner: CGPoint(x: 5, y: 5), flipped: false) == nil)
    }
}

import CoreGraphics
import Testing
@testable import KestrelCore

struct FaceBoxTests {
    let box = FaceBox(
        normalizedBounds: CGRect(x: 0.25, y: 0.5, width: 0.5, height: 0.25),
        imageSize: CGSize(width: 1280, height: 720)
    )

    @Test func scalesBoundsToPixels() {
        #expect(box.pixelBounds == CGRect(x: 320, y: 360, width: 640, height: 180))
    }

    @Test func mapsFaceCornersToBoundsCorners() {
        #expect(box.imagePoint(fromFacePoint: .zero) == CGPoint(x: 320, y: 360))
        #expect(box.imagePoint(fromFacePoint: CGPoint(x: 1, y: 1)) == CGPoint(x: 960, y: 540))
    }

    @Test func mapsFaceCenterToBoundsCenter() {
        #expect(box.imagePoint(fromFacePoint: CGPoint(x: 0.5, y: 0.5)) == CGPoint(x: 640, y: 450))
    }
}

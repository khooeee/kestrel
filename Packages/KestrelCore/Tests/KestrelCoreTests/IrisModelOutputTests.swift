import CoreGraphics
import Foundation
import Testing
@testable import KestrelCore

struct IrisModelOutputTests {
    let crop = EyeCrop(leftCorner: CGPoint(x: 100, y: 200), rightCorner: CGPoint(x: 140, y: 200), flipped: false)!

    @Test func tracesTheEyeOpeningInOrder() throws {
        // Contour point i sits at x = i, y = 32 in crop pixels.
        var contour = [Float](repeating: 0, count: IrisModelOutput.contourCount)
        for index in 0..<71 {
            contour[index * 3] = Float(index)
            contour[index * 3 + 1] = 32
        }
        let iris = [Float](repeating: 32, count: IrisModelOutput.irisCount)
        let eye = try #require(IrisModelOutput.eye(contour: contour, iris: iris, crop: crop))
        let order = eye.outline.map { $0.applying(crop.imageToCrop).x.rounded() }
        #expect(order == [0, 1, 2, 3, 4, 5, 6, 7, 8, 15, 14, 13, 12, 11, 10, 9])
    }

    @Test func irisCenterBecomesThePupil() throws {
        let contour = [Float](repeating: 0, count: IrisModelOutput.contourCount)
        var iris = [Float](repeating: 0, count: IrisModelOutput.irisCount)
        iris[0] = 32
        iris[1] = 32
        let eye = try #require(IrisModelOutput.eye(contour: contour, iris: iris, crop: crop))
        let pupil = try #require(eye.pupil)
        #expect(hypot(pupil.x - 120, pupil.y - 200) < 1e-6)
    }

    @Test func shortOutputsAreRejected() {
        #expect(IrisModelOutput.eye(contour: [1, 2], iris: [3], crop: crop) == nil)
    }
}

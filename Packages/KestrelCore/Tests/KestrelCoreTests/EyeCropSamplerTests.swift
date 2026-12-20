import CoreGraphics
import Foundation
import Testing
@testable import KestrelCore

struct EyeCropSamplerTests {
    /// A 64 × 64 BGRA frame whose red channel counts columns and green counts rows from the top.
    func frame() -> [UInt8] {
        var pixels = [UInt8](repeating: 255, count: 64 * 64 * 4)
        for row in 0..<64 {
            for column in 0..<64 {
                let i = (row * 64 + column) * 4
                pixels[i] = 0                 // blue
                pixels[i + 1] = UInt8(row * 4)    // green
                pixels[i + 2] = UInt8(column * 4) // red
            }
        }
        return pixels
    }

    /// A crop that covers the whole 64 × 64 frame one-to-one.
    func wholeFrame(flipped: Bool) -> EyeCrop {
        let half = 64 / EyeCrop.scale / 2
        return EyeCrop(leftCorner: CGPoint(x: 32 - half, y: 32), rightCorner: CGPoint(x: 32 + half, y: 32), flipped: flipped)!
    }

    func sample(_ crop: EyeCrop) -> [Float] {
        let pixels = frame()
        var output = [Float](repeating: -1, count: EyeCropSampler.count)
        pixels.withUnsafeBytes { bytes in
            output.withUnsafeMutableBufferPointer { out in
                EyeCropSampler.sample(bgra: bytes.baseAddress!, bytesPerRow: 64 * 4, width: 64, height: 64, crop: crop, into: out.baseAddress!)
            }
        }
        return output
    }

    func rgb(_ output: [Float], row: Int, column: Int) -> (Float, Float, Float) {
        let i = (row * 64 + column) * 3
        return (output[i], output[i + 1], output[i + 2])
    }

    @Test func aOneToOneCropCopiesTheFrame() {
        let output = sample(wholeFrame(flipped: false))
        for (row, column) in [(0, 0), (10, 50), (63, 63)] {
            let pixel = rgb(output, row: row, column: column)
            #expect(abs(pixel.0 - Float(column * 4) / 255) < 1e-4)
            #expect(abs(pixel.1 - Float(row * 4) / 255) < 1e-4)
            #expect(pixel.2 == 0)
        }
    }

    @Test func aFlippedCropMirrorsColumns() {
        let output = sample(wholeFrame(flipped: true))
        let pixel = rgb(output, row: 10, column: 0)
        #expect(abs(pixel.0 - Float(63 * 4) / 255) < 1e-4)
        #expect(abs(pixel.1 - Float(10 * 4) / 255) < 1e-4)
    }

    @Test func pointsOutsideTheFrameRepeatTheEdge() {
        // A crop twice the frame's size, so its border falls outside the frame.
        let crop = EyeCrop(leftCorner: CGPoint(x: 32 - 64 / 2.3, y: 32), rightCorner: CGPoint(x: 32 + 64 / 2.3, y: 32), flipped: false)!
        let corner = rgb(sample(crop), row: 0, column: 0)
        #expect(corner.0 == 0 && corner.1 == 0)
    }
}

import CoreGraphics
import Foundation

/// Cuts an eye crop out of a camera frame, ready for the iris model.
///
/// Reads a BGRA frame (rows top to bottom) and writes 64 × 64 RGB pixels as
/// floats from 0 to 1, row by row from the top, which is the model's input
/// layout. Pixels are blended from their four neighbors, and points outside
/// the frame repeat its nearest edge.
public enum EyeCropSampler {
    /// Values written per crop: 64 × 64 pixels × 3 colors.
    public static let count = Int(EyeCrop.size * EyeCrop.size) * 3

    public static func sample(
        bgra base: UnsafeRawPointer,
        bytesPerRow: Int,
        width: Int,
        height: Int,
        crop: EyeCrop,
        into output: UnsafeMutablePointer<Float>
    ) {
        let size = Int(EyeCrop.size)
        let toImage = crop.cropToImage
        var index = 0
        for row in 0..<size {
            for column in 0..<size {
                // Crop pixel centers, converted to a bottom-left origin.
                let cropPoint = CGPoint(x: Double(column) + 0.5, y: EyeCrop.size - (Double(row) + 0.5))
                let image = cropPoint.applying(toImage)
                // Image row numbers count from the top; pixel centers sit at +0.5.
                let x = Double(image.x) - 0.5
                let y = Double(height) - Double(image.y) - 0.5
                let pixel = bilinear(base, bytesPerRow: bytesPerRow, width: width, height: height, x: x, y: y)
                output[index] = pixel.red
                output[index + 1] = pixel.green
                output[index + 2] = pixel.blue
                index += 3
            }
        }
    }

    private static func bilinear(
        _ base: UnsafeRawPointer, bytesPerRow: Int, width: Int, height: Int, x: Double, y: Double
    ) -> (red: Float, green: Float, blue: Float) {
        let x0 = Int(floor(x)), y0 = Int(floor(y))
        let fx = Float(x - floor(x)), fy = Float(y - floor(y))
        func texel(_ column: Int, _ row: Int) -> (Float, Float, Float) {
            let c = min(max(column, 0), width - 1)
            let r = min(max(row, 0), height - 1)
            let pixel = base.advanced(by: r * bytesPerRow + c * 4).assumingMemoryBound(to: UInt8.self)
            return (Float(pixel[2]) / 255, Float(pixel[1]) / 255, Float(pixel[0]) / 255)
        }
        let a = texel(x0, y0), b = texel(x0 + 1, y0), c = texel(x0, y0 + 1), d = texel(x0 + 1, y0 + 1)
        func blend(_ p: Float, _ q: Float, _ r: Float, _ s: Float) -> Float {
            let top = p + (q - p) * fx
            let bottom = r + (s - r) * fx
            return top + (bottom - top) * fy
        }
        return (blend(a.0, b.0, c.0, d.0), blend(a.1, b.1, c.1, d.1), blend(a.2, b.2, c.2, d.2))
    }
}

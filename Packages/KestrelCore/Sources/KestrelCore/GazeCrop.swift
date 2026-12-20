import Accelerate
import simd

/// Projects a BGRA camera frame into a square model input, in B, G, R planes.
/// Both the image and crop use bottom-left coordinates. Memory starts at the top.
public struct GazeCrop: Sendable {
    public let size: Int
    public let imageToCrop: simd_float3x3

    public init(size: Int, imageToCrop: simd_float3x3) {
        self.size = size
        self.imageToCrop = imageToCrop
    }

    public func sample(
        bgra: UnsafeRawBufferPointer, width: Int, height: Int, bytesPerRow: Int,
        into output: UnsafeMutableBufferPointer<Float>
    ) -> Bool {
        guard size > 0, size <= 4096, width > 0, height > 0, bytesPerRow > 0,
              width <= bytesPerRow / 4, height <= bgra.count / bytesPerRow,
              output.count == size * size * 3, let base = bgra.baseAddress, let dest = output.baseAddress,
              imageToCrop.determinant.isFinite, imageToCrop.determinant != 0
        else { return false }
        let (x, y, offset) = imageToCrop.columns
        var warp = vImage_PerpsectiveTransform(
            a: x.x, b: x.y, c: y.x, d: y.y, tx: offset.x, ty: offset.y, vx: x.z, vy: y.z, v: offset.z
        )
        var source = vImage_Buffer(data: UnsafeMutableRawPointer(mutating: base), height: UInt(height),
                                   width: UInt(width), rowBytes: bytesPerRow)
        let count = size * size
        return withUnsafeTemporaryAllocation(of: UInt8.self, capacity: count * 4) { bytes in
            guard let pixels = bytes.baseAddress else { return false }
            var target = vImage_Buffer(data: pixels, height: UInt(size), width: UInt(size), rowBytes: size * 4)
            let status = vImagePerspectiveWarp_ARGB8888(
                &source, &target, nil, &warp, Int32(kvImageInterpolationLinear), nil, vImage_Flags(kvImageEdgeExtend)
            )
            guard status == kvImageNoError else { return false }
            for channel in 0..<3 {
                vDSP_vfltu8(pixels + channel, 4, dest + channel * count, 1, UInt(count))
            }
            return true
        }
    }
}

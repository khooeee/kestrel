import CoreGraphics
import Foundation

/// A 1€ filter for a 2D point, smoothing each axis on its own.
public struct OneEuroPointFilter: Sendable {
    private var x: OneEuroFilter
    private var y: OneEuroFilter

    public init(minCutoff: Double, beta: Double) {
        x = OneEuroFilter(minCutoff: minCutoff, beta: beta)
        y = OneEuroFilter(minCutoff: minCutoff, beta: beta)
    }

    public mutating func filter(_ point: CGPoint, at time: TimeInterval) -> CGPoint {
        CGPoint(x: x.filter(point.x, at: time), y: y.filter(point.y, at: time))
    }
}

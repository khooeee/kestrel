import Foundation

/// Measures frames per second over a sliding time window.
public struct FrameRateMeter: Sendable {
    /// How many seconds of frames the rate is averaged over.
    public let window: TimeInterval
    private var times: [TimeInterval] = []

    public init(window: TimeInterval = 1) {
        self.window = window
    }

    /// Records a frame at `time` seconds and returns the current rate.
    ///
    /// Returns 0 until there are two frames to compare. A time earlier than
    /// the last one, such as after switching cameras, starts the count over.
    public mutating func record(_ time: TimeInterval) -> Double {
        if let last = times.last, time < last {
            times.removeAll()
        }
        times.append(time)
        times.removeAll { $0 < time - window }
        guard let first = times.first, times.count > 1, time > first else { return 0 }
        return Double(times.count - 1) / (time - first)
    }
}

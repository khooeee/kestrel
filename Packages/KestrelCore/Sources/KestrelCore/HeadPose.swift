/// Which way the head is turned, in radians.
///
/// Each angle is nil when face detection did not report it.
public struct HeadPose: Sendable, Equatable {
    /// Tilt toward a shoulder.
    public var roll: Double?
    /// Turn left or right.
    public var yaw: Double?
    /// Nod up or down.
    public var pitch: Double?

    public init(roll: Double?, yaw: Double?, pitch: Double?) {
        self.roll = roll
        self.yaw = yaw
        self.pitch = pitch
    }
}

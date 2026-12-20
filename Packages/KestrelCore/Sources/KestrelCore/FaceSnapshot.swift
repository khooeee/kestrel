import CoreGraphics

/// Everything the tracker found about one face in a single camera frame.
public struct FaceSnapshot: Sendable, Equatable {
    /// Size of the camera image in pixels.
    public var imageSize: CGSize
    /// Face bounds in image pixels, origin bottom-left.
    public var bounds: CGRect
    /// The eye Vision calls left.
    public var leftEye: EyeSnapshot
    /// The eye Vision calls right.
    public var rightEye: EyeSnapshot
    public var headPose: HeadPose
    /// Face normalization anchors in bottom-left image pixels.
    public var noseBase: CGPoint?
    public var mouthCenter: CGPoint?
    /// Which detector placed the eyes and pupils.
    public var pupilSource: PupilSource

    public init(
        imageSize: CGSize,
        bounds: CGRect,
        leftEye: EyeSnapshot,
        rightEye: EyeSnapshot,
        headPose: HeadPose,
        pupilSource: PupilSource = .vision,
        noseBase: CGPoint? = nil,
        mouthCenter: CGPoint? = nil
    ) {
        self.imageSize = imageSize
        self.bounds = bounds
        self.leftEye = leftEye
        self.rightEye = rightEye
        self.headPose = headPose
        self.pupilSource = pupilSource
        self.noseBase = noseBase
        self.mouthCenter = mouthCenter
    }
}

/// Which detector placed the eye outlines and pupils in a face snapshot.
public enum PupilSource: Sendable, Equatable {
    /// Apple's Vision face landmarks: quick but coarse.
    case vision
    /// MediaPipe's iris model run on a close crop of each eye: much finer.
    case irisModel
}

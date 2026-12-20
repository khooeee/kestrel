import CoreGraphics
import Foundation

/// A fitted screen mapping and the conditions it was measured under.
public struct SavedCalibration: Codable {
    public static let currentVersion = 2

    public var version: Int?
    public var model: PolynomialGazeModel
    public var displayID: CGDirectDisplayID
    public var cameraID: String?
    public var date: Date
    /// Display units depend on whether the screen reported its physical size.
    public var averageError: String?

    public init(model: PolynomialGazeModel, displayID: CGDirectDisplayID, cameraID: String?, averageError: String) {
        version = Self.currentVersion
        self.model = model
        self.displayID = displayID
        self.cameraID = cameraID
        date = Date()
        self.averageError = averageError
    }
}

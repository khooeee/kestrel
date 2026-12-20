import CoreGraphics
import Foundation
import KestrelCore

/// A calibration kept between launches, with the screen and camera it was
/// made for.
struct SavedCalibration: Codable {
    /// Bumped whenever the eye measurements change meaning, so older
    /// calibrations are dropped instead of misplacing the cursor.
    /// 2: pupils from the iris model.
    static let currentVersion = 2

    /// Missing in calibrations saved before versioning.
    var version: Int?
    var model: PolynomialGazeModel
    var displayID: CGDirectDisplayID
    var cameraID: String?
    var date: Date
}

import CoreGraphics
import Foundation
import KestrelCore

/// A calibration kept between launches, with the screen and camera it was
/// made for.
struct SavedCalibration: Codable {
    var model: PolynomialGazeModel
    var displayID: CGDirectDisplayID
    var cameraID: String?
    var date: Date
}

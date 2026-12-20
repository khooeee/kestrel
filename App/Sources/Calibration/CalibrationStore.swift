import Foundation

/// Keeps the latest calibration in user defaults.
enum CalibrationStore {
    private static let key = "calibration"

    static func load() -> SavedCalibration? {
        guard let data = UserDefaults.standard.data(forKey: key) else { return nil }
        return try? JSONDecoder().decode(SavedCalibration.self, from: data)
    }

    static func save(_ calibration: SavedCalibration) {
        guard let data = try? JSONEncoder().encode(calibration) else { return }
        UserDefaults.standard.set(data, forKey: key)
    }
}

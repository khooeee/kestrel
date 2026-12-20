import Foundation

/// Keeps the latest calibration in user defaults. A calibration from an older
/// version of the eye measurements reads as none.
enum CalibrationStore {
    private static let key = "calibration"

    static func load() -> SavedCalibration? {
        guard let data = UserDefaults.standard.data(forKey: key),
              let calibration = try? JSONDecoder().decode(SavedCalibration.self, from: data),
              calibration.version == SavedCalibration.currentVersion
        else { return nil }
        return calibration
    }

    static func save(_ calibration: SavedCalibration) {
        guard let data = try? JSONEncoder().encode(calibration) else { return }
        UserDefaults.standard.set(data, forKey: key)
    }
}

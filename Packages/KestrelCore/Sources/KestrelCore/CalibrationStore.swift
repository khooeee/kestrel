import Foundation

/// Keeps one calibration per gaze model, including the last check-dot score.
public struct CalibrationStore {
    private let defaults: UserDefaults

    public init(defaults: UserDefaults = .standard) {
        self.defaults = defaults
    }

    public var selected: GazeModel {
        get { defaults.string(forKey: "gazeModel").flatMap(GazeModel.init) ?? .vision }
        nonmutating set { defaults.set(newValue.rawValue, forKey: "gazeModel") }
    }

    private func key(for model: GazeModel) -> String {
        // Version 2 was saved before there was a menu and used Iris.
        model == .iris ? "calibration" : "calibration.\(model.rawValue)"
    }

    public func load(for model: GazeModel) -> SavedCalibration? {
        guard let data = defaults.data(forKey: key(for: model)),
              let saved = try? JSONDecoder().decode(SavedCalibration.self, from: data),
              saved.version == SavedCalibration.currentVersion
        else { return nil }
        return saved
    }

    public func save(_ calibration: SavedCalibration, for model: GazeModel) {
        guard let data = try? JSONEncoder().encode(calibration) else { return }
        defaults.set(data, forKey: key(for: model))
    }
}

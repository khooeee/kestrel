import Foundation

/// Remembers which camera was chosen in the menu.
enum CameraPreference {
    private static let key = "cameraID"

    /// The chosen camera's unique ID, or nil when none has been chosen.
    static var storedID: String? {
        get { UserDefaults.standard.string(forKey: key) }
        set { UserDefaults.standard.set(newValue, forKey: key) }
    }
}

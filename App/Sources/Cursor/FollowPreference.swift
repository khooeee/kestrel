import Foundation

/// Remembers whether Follow Gaze was on, so it comes back at the next launch.
enum FollowPreference {
    private static let key = "followGaze"

    static var isOn: Bool {
        get { UserDefaults.standard.bool(forKey: key) }
        set { UserDefaults.standard.set(newValue, forKey: key) }
    }
}

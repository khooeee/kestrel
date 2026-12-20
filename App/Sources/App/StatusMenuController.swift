import AppKit
import KestrelCore

/// The eye icon in the menu bar and its menu. The icon fills in while the
/// cursor follows your gaze.
@MainActor
final class StatusMenuController: NSObject, NSMenuItemValidation {
    /// What the menu does, and the state it shows.
    struct Actions {
        var calibrate: () -> Void
        var toggleFollow: () -> Void
        var toggleGazeDot: () -> Void
        var showDebugWindow: () -> Void
        var selectModel: (GazeModel) -> Void
        var selectCamera: (String) -> Void
        var isFollowing: () -> Bool
        var isGazeDotVisible: () -> Bool
        var isCalibrated: () -> Bool
    }

    private let statusItem = NSStatusBar.system.statusItem(withLength: NSStatusItem.squareLength)
    private let modelMenu = ModelMenu()
    private let cameraMenu = CameraMenu()
    private let actions: Actions

    init(actions: Actions) {
        self.actions = actions
        super.init()
        modelMenu.onSelect = actions.selectModel
        cameraMenu.onSelect = actions.selectCamera
        setFollowing(false)

        let menu = NSMenu()
        // Shows the global shortcut; GlobalHotKey makes it work outside the menu.
        let follow = menu.addItem(withTitle: "Follow Gaze", action: #selector(toggleFollow), keyEquivalent: "g")
        follow.keyEquivalentModifierMask = [.control, .option, .command]
        follow.target = self
        menu.addItem(withTitle: "Calibrate…", action: #selector(calibrate), keyEquivalent: "").target = self
        menu.addItem(withTitle: "Show Gaze Dot", action: #selector(toggleGazeDot), keyEquivalent: "").target = self
        menu.addItem(.separator())
        menu.addItem(withTitle: "Show Debug Window", action: #selector(showDebugWindow), keyEquivalent: "").target = self
        menu.addItem(withTitle: "Model", action: nil, keyEquivalent: "").submenu = modelMenu.menu
        let cameraItem = menu.addItem(withTitle: "Camera", action: nil, keyEquivalent: "")
        cameraItem.submenu = cameraMenu.menu
        menu.addItem(.separator())
        menu.addItem(withTitle: "Quit Kestrel", action: #selector(NSApplication.terminate(_:)), keyEquivalent: "q")
        statusItem.menu = menu
    }

    func setFollowing(_ following: Bool) {
        let image = NSImage(systemSymbolName: following ? "eye.fill" : "eye", accessibilityDescription: "Kestrel")
        image?.isTemplate = true
        statusItem.button?.image = image
    }

    func validateMenuItem(_ menuItem: NSMenuItem) -> Bool {
        switch menuItem.action {
        case #selector(toggleFollow):
            menuItem.state = actions.isFollowing() ? .on : .off
            return actions.isCalibrated()
        case #selector(toggleGazeDot):
            menuItem.state = actions.isGazeDotVisible() ? .on : .off
            return actions.isCalibrated()
        default:
            return true
        }
    }

    @objc private func toggleFollow() {
        actions.toggleFollow()
    }

    @objc private func calibrate() {
        actions.calibrate()
    }

    @objc private func toggleGazeDot() {
        actions.toggleGazeDot()
    }

    @objc private func showDebugWindow() {
        actions.showDebugWindow()
    }
}

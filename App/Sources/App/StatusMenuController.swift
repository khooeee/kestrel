import AppKit

/// The eye icon in the menu bar and its menu.
@MainActor
final class StatusMenuController: NSObject, NSMenuItemValidation {
    /// What the menu does, and the state it shows.
    struct Actions {
        var calibrate: () -> Void
        var toggleGazeDot: () -> Void
        var showDebugWindow: () -> Void
        var selectCamera: (String) -> Void
        var isGazeDotVisible: () -> Bool
        var isCalibrated: () -> Bool
    }

    private let statusItem = NSStatusBar.system.statusItem(withLength: NSStatusItem.squareLength)
    private let cameraMenu = CameraMenu()
    private let actions: Actions

    init(actions: Actions) {
        self.actions = actions
        super.init()
        cameraMenu.onSelect = actions.selectCamera

        let image = NSImage(systemSymbolName: "eye", accessibilityDescription: "Kestrel")
        image?.isTemplate = true
        statusItem.button?.image = image

        let menu = NSMenu()
        menu.addItem(withTitle: "Calibrate…", action: #selector(calibrate), keyEquivalent: "").target = self
        menu.addItem(withTitle: "Show Gaze Dot", action: #selector(toggleGazeDot), keyEquivalent: "").target = self
        menu.addItem(.separator())
        menu.addItem(withTitle: "Show Debug Window", action: #selector(showDebugWindow), keyEquivalent: "").target = self
        let cameraItem = menu.addItem(withTitle: "Camera", action: nil, keyEquivalent: "")
        cameraItem.submenu = cameraMenu.menu
        menu.addItem(.separator())
        menu.addItem(withTitle: "Quit Kestrel", action: #selector(NSApplication.terminate(_:)), keyEquivalent: "q")
        statusItem.menu = menu
    }

    func validateMenuItem(_ menuItem: NSMenuItem) -> Bool {
        guard menuItem.action == #selector(toggleGazeDot) else { return true }
        menuItem.state = actions.isGazeDotVisible() ? .on : .off
        return actions.isCalibrated()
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

import AppKit

/// The eye icon in the menu bar and its menu.
@MainActor
final class StatusMenuController: NSObject {
    private let statusItem = NSStatusBar.system.statusItem(withLength: NSStatusItem.squareLength)
    private let cameraMenu = CameraMenu()
    private let onShowDebugWindow: () -> Void

    init(onShowDebugWindow: @escaping () -> Void, onSelectCamera: @escaping (String) -> Void) {
        self.onShowDebugWindow = onShowDebugWindow
        super.init()
        cameraMenu.onSelect = onSelectCamera

        let image = NSImage(systemSymbolName: "eye", accessibilityDescription: "Kestrel")
        image?.isTemplate = true
        statusItem.button?.image = image

        let menu = NSMenu()
        let debugItem = menu.addItem(withTitle: "Show Debug Window", action: #selector(showDebugWindow), keyEquivalent: "")
        debugItem.target = self
        let cameraItem = menu.addItem(withTitle: "Camera", action: nil, keyEquivalent: "")
        cameraItem.submenu = cameraMenu.menu
        menu.addItem(.separator())
        menu.addItem(withTitle: "Quit Kestrel", action: #selector(NSApplication.terminate(_:)), keyEquivalent: "q")
        statusItem.menu = menu
    }

    @objc private func showDebugWindow() {
        onShowDebugWindow()
    }
}

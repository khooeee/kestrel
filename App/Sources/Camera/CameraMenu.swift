import AppKit

/// The Camera submenu. It lists the connected cameras each time it opens and
/// checks the one in use.
@MainActor
final class CameraMenu: NSObject, NSMenuDelegate {
    let menu = NSMenu(title: "Camera")
    var onSelect: ((String) -> Void)?

    override init() {
        super.init()
        menu.delegate = self
    }

    func menuNeedsUpdate(_ menu: NSMenu) {
        menu.removeAllItems()
        let cameras = CameraDevices.available()
        guard !cameras.isEmpty else {
            menu.addItem(withTitle: "No Cameras", action: nil, keyEquivalent: "").isEnabled = false
            return
        }
        let current = CameraDevices.preferred()?.uniqueID
        for camera in cameras {
            let item = menu.addItem(withTitle: camera.localizedName, action: #selector(choose(_:)), keyEquivalent: "")
            item.target = self
            item.representedObject = camera.uniqueID
            item.state = camera.uniqueID == current ? .on : .off
        }
    }

    @objc private func choose(_ item: NSMenuItem) {
        guard let id = item.representedObject as? String else { return }
        onSelect?(id)
    }
}

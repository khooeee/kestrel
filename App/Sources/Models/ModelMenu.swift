import AppKit
import KestrelCore

@MainActor
final class ModelMenu: NSObject, NSMenuDelegate {
    private let installer = ModelInstaller()
    let menu = NSMenu(title: "Model")
    var onSelect: ((GazeModel) -> Void)?

    override init() {
        super.init()
        menu.delegate = self
        menu.autoenablesItems = false
    }

    func menuNeedsUpdate(_ menu: NSMenu) {
        menu.removeAllItems()
        let store = CalibrationStore()
        for model in GazeModel.allCases {
            if model == .eth { menu.addItem(.separator()) }
            let saved = store.load(for: model)
            let suffix: String
            if installer.installing == model {
                suffix = "Installing…"
            } else if !model.installed {
                suffix = "Install…"
            } else {
                suffix = saved?.averageError ?? (saved == nil ? "Calibrate…" : "Calibrated")
            }
            let item = menu.addItem(withTitle: "\(model.title) — \(suffix)", action: #selector(choose(_:)), keyEquivalent: "")
            item.target = self
            item.isEnabled = installer.installing == nil || model.installed
            item.representedObject = model.rawValue
            item.state = model == store.selected ? .on : .off
        }
    }

    @objc private func choose(_ item: NSMenuItem) {
        guard let id = item.representedObject as? String, let model = GazeModel(rawValue: id) else { return }
        if model.installed {
            onSelect?(model)
        } else {
            installer.offer(model)
        }
    }
}

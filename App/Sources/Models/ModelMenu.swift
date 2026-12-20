import AppKit
import KestrelCore

@MainActor
final class ModelMenu: NSObject, NSMenuDelegate {
    let menu = NSMenu(title: "Model")
    var onSelect: ((GazeModel) -> Void)?

    override init() {
        super.init()
        menu.delegate = self
    }

    func menuNeedsUpdate(_ menu: NSMenu) {
        menu.removeAllItems()
        let store = CalibrationStore()
        for model in GazeModel.allCases {
            let saved = store.load(for: model)
            let suffix = saved?.averageError ?? (saved == nil ? "Calibrate…" : "Calibrated")
            let item = menu.addItem(withTitle: "\(model.title) — \(suffix)", action: #selector(choose(_:)), keyEquivalent: "")
            item.target = self
            item.representedObject = model.rawValue
            item.state = model == store.selected ? .on : .off
        }
    }

    @objc private func choose(_ item: NSMenuItem) {
        guard let id = item.representedObject as? String, let model = GazeModel(rawValue: id) else { return }
        onSelect?(model)
    }
}

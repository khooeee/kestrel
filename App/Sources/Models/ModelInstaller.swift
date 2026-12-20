import AppKit
import KestrelCore

/// Downloads only on request. A model becomes selectable after its local
/// conversion has passed a prediction comparison against PyTorch.
@MainActor
final class ModelInstaller {
    private(set) var installing: GazeModel?

    private var uv: URL? {
        let home = FileManager.default.homeDirectoryForCurrentUser
        return [
            URL(fileURLWithPath: "/opt/homebrew/bin/uv"),
            URL(fileURLWithPath: "/usr/local/bin/uv"),
            home.appending(path: ".local/bin/uv"),
            home.appending(path: ".cargo/bin/uv"),
        ].first { FileManager.default.isExecutableFile(atPath: $0.path) }
    }

    func offer(_ model: GazeModel) {
        guard model.localName != nil, installing == nil else { return }
        let command = "make install-\(model.rawValue)"
        let script = Bundle.main.url(forResource: "install", withExtension: "py")
        guard let uv, let script else {
            explain("Install \(model.title) from Terminal", """
            With Xcode and uv installed, run \(command) in the Kestrel folder. \
            The converter downloads a ptgaze model for personal testing and verifies it on this Mac.
            """)
            return
        }
        let alert = NSAlert()
        alert.messageText = "Install \(model.title) for personal testing?"
        let size = model == .eth ? 45 : 12
        alert.informativeText = """
        Kestrel will use uv and Xcode to download the independently trained ptgaze model \
        (\(size) MB) from Hugging Face and convert it on this Mac. The first install also \
        downloads Python tools. Camera images stay on this Mac.

        The training data has research restrictions. Keep this model for personal testing. \
        You can also run \(command) in the Kestrel folder.
        """
        alert.addButton(withTitle: "Install")
        alert.addButton(withTitle: "Cancel")
        alert.addButton(withTitle: "View Model Terms")
        NSApp.activate()
        let response = alert.runModal()
        if response == .alertThirdButtonReturn {
            let repo = model == .eth ? "ptgaze-eth-xgaze-resnet18" : "ptgaze-mpiifacegaze-resnet-simple"
            if let url = URL(string: "https://huggingface.co/hysts/\(repo)") { NSWorkspace.shared.open(url) }
            return
        }
        guard response == .alertFirstButtonReturn else { return }

        let process = Process()
        process.executableURL = uv
        process.arguments = ["run", "--no-config", "--no-project", "--script", script.path, "--model", model.rawValue]
        process.currentDirectoryURL = script.deletingLastPathComponent()
        process.terminationHandler = { [weak self] task in
            let succeeded = task.terminationStatus == 0
            Task { @MainActor in self?.finish(model, success: succeeded) }
        }
        installing = model
        do {
            try process.run()
        } catch {
            finish(model, success: false)
        }
    }

    private func finish(_ model: GazeModel, success: Bool) {
        installing = nil
        if success && model.installed {
            explain("\(model.title) is ready", "Choose it in the Model menu to start using it.")
        } else {
            explain("Couldn’t install \(model.title)", """
            Check your connection and Xcode installation. To see the error, run \
            make install-\(model.rawValue) in the Kestrel folder.
            """)
        }
    }

    private func explain(_ title: String, _ detail: String) {
        let alert = NSAlert()
        alert.messageText = title
        alert.informativeText = detail
        NSApp.activate()
        alert.runModal()
    }
}

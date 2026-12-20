import Foundation
import KestrelCore

extension GazeModel {
    var localURL: URL? {
        guard let name = localName else { return nil }
        return URL.applicationSupportDirectory
            .appending(path: "Kestrel/Models/\(name)-v1.mlmodelc", directoryHint: .isDirectory)
    }

    var installed: Bool {
        guard let localURL else { return true }
        return FileManager.default.fileExists(atPath: localURL.appending(path: "coremldata.bin").path)
    }
}

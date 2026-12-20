import Foundation
import Testing
@testable import KestrelCore

struct CalibrationStoreTests {
    @Test func separatesModelsAndPreservesLegacyIris() throws {
        let suite = UUID().uuidString
        let defaults = try #require(UserDefaults(suiteName: suite))
        defer { defaults.removePersistentDomain(forName: suite) }
        let store = CalibrationStore(defaults: defaults)
        #expect(store.selected == .vision)
        let fit = PolynomialGazeModel(center: .init(x: 0, y: 0), spread: .init(x: 1, y: 1), xWeights: [], yWeights: [])
        var saved = SavedCalibration(model: fit, displayID: 2, cameraID: "usb", averageError: "2.1 cm")
        saved.averageError = nil
        defaults.set(try JSONEncoder().encode(saved), forKey: "calibration")
        #expect(store.load(for: .iris)?.cameraID == "usb")
        #expect(store.load(for: .vision) == nil)
        for (index, model) in GazeModel.allCases.enumerated() {
            saved.averageError = "\(index) cm"
            store.save(saved, for: model)
            store.selected = model
            #expect(CalibrationStore(defaults: defaults).selected == model)
        }
        for (index, model) in GazeModel.allCases.enumerated() {
            #expect(store.load(for: model)?.averageError == "\(index) cm")
        }
        saved.version = 1
        store.save(saved, for: .iris)
        #expect(store.load(for: .iris) == nil)
        #expect(store.load(for: .vision) != nil)
    }
}

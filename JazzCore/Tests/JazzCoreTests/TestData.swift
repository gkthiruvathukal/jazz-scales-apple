import Foundation
@testable import JazzCore

/// The app's own data files, read in place so there is no second copy to drift.
enum TestData {
    static let root = URL(filePath: #filePath)
        .deletingLastPathComponent()  // JazzCoreTests
        .deletingLastPathComponent()  // Tests
        .deletingLastPathComponent()  // JazzCore
        .deletingLastPathComponent()  // repository

    static func read(_ path: String) throws -> Data {
        try Data(contentsOf: root.appending(path: path))
    }

    static func scalesJSON() throws -> Data { try read("JazzScales/Resources/scales.json") }
    static func scaleData() throws -> ScaleData { try ScaleData.parse(scalesJSON()) }
}

import CryptoKit
import Foundation
import Testing
@testable import JazzCore

/// Checks that the Swift port of `sequence.ts` builds exactly the same notes and labels as the web app,
/// for every scale x key x interval pattern. The expected values come from the web app's real code via
/// `tools/gen-sequence-fixtures.mjs`.
struct SequenceParityTests {
    struct Fixture: Decodable {
        struct Case: Decodable { let notes: String; let labels: String }
        let scalesSha256: String
        let patterns: [String]
        let count: Int
        let cases: [String: Case]
    }

    let fixture: Fixture

    init() throws {
        fixture = try JSONDecoder().decode(
            Fixture.self, from: TestData.read("JazzScalesTests/Fixtures/sequence-fixtures.json"))
    }

    /// Same encoding as the generator: every field of scales.json, in the same order.
    private func encode(_ n: Note) -> String {
        [
            n.spelling.letter, n.spelling.accidental, String(n.octave), String(n.midi),
            n.sharp.letter, n.sharp.accidental, n.flat.letter, n.flat.accidental,
        ].joined(separator: "|")
    }

    @Test func fixtureMatchesTheAppsScalesJSON() throws {
        let sha = SHA256.hash(data: try TestData.scalesJSON()).map { String(format: "%02x", $0) }.joined()
        #expect(sha == fixture.scalesSha256, "scales.json changed; run: node tools/gen-sequence-fixtures.mjs")
    }

    @Test func coversEveryScaleKeyAndPattern() throws {
        let data = try TestData.scaleData()
        #expect(data.scales.count == 26)
        #expect(data.keys.count == 14)
        #expect(IntervalPattern.all.map(\.id) == fixture.patterns)
        #expect(data.charts.count * IntervalPattern.all.count == 2548)
        #expect(fixture.count == 2548)
    }

    @Test func sequencesMatchTheWebApp() throws {
        var failures: [String] = []
        var checked = 0
        for chart in try TestData.scaleData().charts {
            for pattern in IntervalPattern.all {
                let id = "\(chart.key)|\(chart.scale)|\(pattern.id)"
                guard let expected = fixture.cases[id] else {
                    failures.append("\(id): missing from fixture")
                    continue
                }
                let phrase = sequenceForChart(chart, patternID: pattern.id)
                let notes = phrase.notes.map(encode).joined(separator: ";")
                let labels = phrase.labels.joined(separator: ";")
                if notes != expected.notes { failures.append("\(id): notes \(notes), expected \(expected.notes)") }
                if labels != expected.labels { failures.append("\(id): labels \(labels), expected \(expected.labels)") }
                checked += 1
            }
        }
        #expect(checked == 2548)
        #expect(failures.isEmpty, "\(failures.count) differences, first: \(failures.prefix(5))")
    }
}

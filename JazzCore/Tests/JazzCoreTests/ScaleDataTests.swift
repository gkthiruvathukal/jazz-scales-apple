import Testing
@testable import JazzCore

struct ScaleDataTests {
    @Test func everyScaleIsGroupedExactlyOnce() throws {
        let scales = try TestData.scaleData().scales
        let groups = groupScales(scales)
        #expect(groups.flatMap(\.scales).sorted() == scales.sorted())
        #expect(groups.map(\.scales.count) == [7, 7, 1, 11])
    }

    @Test func accidentalPreferenceChangesSpellingOnly() throws {
        let chart = try #require(try TestData.scaleData().chart(key: "C", scale: "Natural Minor (Aeolian)"))
        let note = chart.notes[2]  // E flat
        #expect(note.spelled(.auto) == note)
        #expect(note.spelled(.sharps).spelling == Spelling(letter: "D", accidental: "#"))
        #expect(note.spelled(.flats).spelling == Spelling(letter: "E", accidental: "b"))
        #expect(note.spelled(.sharps).midi == note.midi)
    }

    @Test func chordSymbolsUseMusicalAccidentals() throws {
        let data = try TestData.scaleData()
        for chart in data.charts {
            #expect(!chart.prettyChord.contains("#"))
            #expect(chart.prettyChord.firstMatch(of: /^[A-G]b|b\d/) == nil, "\(chart.chord)")
        }
    }
}

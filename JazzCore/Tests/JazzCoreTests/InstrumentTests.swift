import Testing
@testable import JazzCore

struct InstrumentTests {
    @Test func listMatchesAndroid() {
        #expect(Instrument.all.count == 17)
        #expect(Set(Instrument.all.map(\.id)).count == 17)
        #expect(Instrument.all[0].isPiano)
        #expect(Set(Instrument.all.map(\.group)) == Set(Instrument.groups))
        for i in Instrument.all {
            let expected = i.group == "Bass" ? -2 : ["trombone", "tenor_sax"].contains(i.id) ? -1 : 0
            #expect(i.octave == expected, "\(i.id)")
        }
    }

    @Test(arguments: Instrument.all.filter { !$0.isPiano })
    func samplesDecode(instrument: Instrument) throws {
        let bank = try SampleBank.loadMP3(
            directory: TestData.root.appending(path: "JazzScales/Resources/instruments/\(instrument.id)"))
        // 25 recordings, minus any that are digital silence.
        #expect(bank.notes.count > 12 && bank.notes.count <= 25)
        #expect(bank.gain > 0.25 && bank.gain <= 16)
    }

    @Test func silenceAndTrimming() {
        #expect(isSilent([0, 32, -32]))
        #expect(!isSilent([0, 33]))
        #expect(trimLeadingSilence([0, 5, 100, 0]) == [100, 0])
        #expect(trimLeadingSilence([Int16](repeating: 0, count: 5000)).count == 590)
    }

    @Test func loudnessMatchesTheReferenceWithoutClipping() {
        #expect(abs(loudnessGain(medianRMS: referenceRMS / 2, peak: 0.1) - 2) < 1e-9)
        #expect(abs(loudnessGain(medianRMS: 0.02, peak: 0.2) - peakCeiling / 0.2) < 1e-9)
        #expect(loudnessGain(medianRMS: 0, peak: 0) == 1)
    }
}

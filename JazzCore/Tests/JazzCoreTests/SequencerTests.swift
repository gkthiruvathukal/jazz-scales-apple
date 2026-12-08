import Testing
@testable import JazzCore

struct SequencerTests {
    /// A one-frame-long click per note, so onsets are easy to find.
    private let click = SampleBank(recordings: [60: [16384, 16384]])
    private let held = SampleBank(recordings: [60: [Int16](repeating: 16384, count: 200_000)])

    private func render(_ sequencer: Sequencer, frames: Int, time: Int = 0, block: Int = 512) -> [Float] {
        var out = [Float](repeating: 0, count: frames)
        out.withUnsafeMutableBufferPointer { all in
            var start = 0
            while start < frames {
                let part = UnsafeMutableBufferPointer(rebasing: all[start..<min(frames, start + block)])
                sequencer.render(into: part, time: UInt64(time + start), ticksPerFrame: 1)
                start += block
            }
        }
        return out
    }

    private func onsets(_ audio: [Float]) -> [Int] {
        audio.indices.filter { audio[$0] != 0 && ($0 == 0 || audio[$0 - 1] == 0) }
    }

    @Test func straightEighthsAt120AreAQuarterSecondApart() {
        let s = Sequencer(notes: [60, 60, 60, 60], bank: click, settings: .init(bpm: 120, loop: false))
        #expect(onsets(render(s, frames: 60_000)) == [0, 11025, 22050, 33075])
        #expect(s.isFinished)
    }

    @Test func tripletSwingDelaysTheOffBeat() {
        let s = Sequencer(notes: [60, 60, 60, 60], bank: click, settings: .init(bpm: 60, loop: false, swingRatio: 2))
        #expect(onsets(render(s, frames: 100_000)) == [0, 29400, 44100, 73500])
    }

    @Test func loopingRepeatsAndNeverFinishes() {
        let s = Sequencer(notes: [60, 60], bank: click, settings: .init(bpm: 120))
        #expect(onsets(render(s, frames: 40_000)) == [0, 11025, 22050, 33075])
        #expect(!s.isFinished)
    }

    @Test func pauseFadesOutAndResumeContinuesInPlace() {
        let s = Sequencer(notes: [60, 60], bank: click, settings: .init(bpm: 120, loop: false))
        _ = render(s, frames: 5120)
        s.isPaused = true
        #expect(onsets(render(s, frames: 51_200)).isEmpty)
        s.isPaused = false
        // The fade is back to full well before the second note, which keeps its distance from the first.
        #expect(onsets(render(s, frames: 20_000)) == [11025 - 5120])
    }

    @Test func notesAreReportedOnlyOnceHeard() {
        let s = Sequencer(notes: [60, 60, 60], bank: click, settings: .init(bpm: 120, loop: false))
        _ = render(s, frames: 30_000, time: 1000)
        #expect(s.noteHeard(by: 999) == nil)
        #expect(s.noteHeard(by: 1000) == 0)
        #expect(s.noteHeard(by: 1000) == nil)
        #expect(s.noteHeard(by: 100_000) == 2)
    }

    @Test func releaseEndsAHeldNoteAndThePianoRingsOn() {
        let settings = PlaybackSettings(bpm: 120, loop: false)
        let released = Sequencer(notes: [60], bank: held, releaseSeconds: 0.1, settings: settings)
        let ringing = Sequencer(notes: [60], bank: held, settings: settings)
        // A lone note lasts a whole beat: 22050 frames, then 4410 of release.
        #expect(render(released, frames: 30_000)[27_000] == 0)
        #expect(render(ringing, frames: 30_000)[27_000] != 0)
    }

    @Test func thePianoSamplesLoad() throws {
        let bank = try SampleBank.loadPCM(directory: TestData.root.appending(path: "JazzScales/Resources/piano"))
        #expect(bank.notes.count == 28)
        #expect(bank.nearest(61).midi == 60)
        #expect(bank.nearest(20).midi == 48)
    }
}

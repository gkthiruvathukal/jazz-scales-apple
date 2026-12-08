import CAtomics
import Foundation

/// A value written on one thread and read on another without locks.
private struct Shared {
    private let cell: OpaquePointer
    init(_ value: Int) { cell = jz_atomic_create(Int64(value)) }
    var value: Int {
        get { Int(jz_atomic_load(cell)) }
        nonmutating set { jz_atomic_store(cell, Int64(newValue)) }
    }
    func destroy() { jz_atomic_destroy(cell) }
}

/// Settings that can change while playing. Read on every note.
public struct PlaybackSettings: Equatable, Sendable {
    public var bpm: Int
    public var loop: Bool
    public var swingRatio: Double
    public var accent: Int
    public var downbeat: Int
    /// Playback-only transposition in semitones. The notation never changes.
    public var transpose: Int

    public init(
        bpm: Int = 96, loop: Bool = true, swingRatio: Double = 1, accent: Int = 20, downbeat: Int = 100,
        transpose: Int = 0
    ) {
        self.bpm = bpm
        self.loop = loop
        self.swingRatio = swingRatio
        self.accent = accent
        self.downbeat = downbeat
        self.transpose = transpose
    }
}

/// A small sampler and sequencer for one run of Play: eighth notes timed by the sample clock.
///
/// `render` belongs to the audio thread and does not allocate, lock or touch files. Everything else
/// belongs to one controlling thread.
public final class Sequencer: @unchecked Sendable {
    public static let sampleRate = 44100.0
    private static let maxVoices = 24
    private static let queueSize = 64
    private static let pauseFadeSeconds = 0.08

    private struct Voice {
        var data = UnsafeMutableBufferPointer<Int16>(start: nil, count: 0)
        var rate = 1.0
        var position = 0.0
        var gain: Float = 0
        var delay = 0
        var age = 0
        var gate = Int.max  // frames held before the release starts
        var release = 1  // frames of the fade-out after the gate
        var active = false
    }

    private let bank: SampleBank
    private let releaseFrames: Int?
    private let notes: UnsafeMutableBufferPointer<Int>
    private let voices: UnsafeMutableBufferPointer<Voice>

    // Audio thread only.
    private var frame = 0
    private var nextStart = 0
    private var nextIndex = 0
    private var nextVoice = 0
    private var scheduling = true
    private var fade: Float = 1

    // Shared.
    private let bpm = Shared(96), loop = Shared(1), ratioMillionths = Shared(1_000_000)
    private let accent = Shared(20), downbeat = Shared(100), transpose = Shared(0)
    private let pausedFlag = Shared(0), finishedFlag = Shared(0)
    // Notes that have been mixed but maybe not heard: a single-producer, single-consumer ring.
    private let queueTimes: UnsafeMutableBufferPointer<UInt64>
    private let queueIndices: UnsafeMutableBufferPointer<Int>
    private let written = Shared(0), read = Shared(0)

    /// `releaseSeconds` is how quickly a note fades once its duration is over; nil lets it ring (piano).
    public init(notes midiNotes: [Int], bank: SampleBank, releaseSeconds: Double? = nil, settings: PlaybackSettings) {
        self.bank = bank
        releaseFrames = releaseSeconds.map { max(1, Int($0 * Self.sampleRate)) }
        notes = .allocate(capacity: midiNotes.count)
        _ = notes.initialize(from: midiNotes)
        voices = .allocate(capacity: Self.maxVoices)
        voices.initialize(repeating: Voice())
        queueTimes = .allocate(capacity: Self.queueSize)
        queueTimes.initialize(repeating: 0)
        queueIndices = .allocate(capacity: Self.queueSize)
        queueIndices.initialize(repeating: 0)
        apply(settings)
        if midiNotes.isEmpty || bank.isEmpty {
            scheduling = false
        }
    }

    deinit {
        notes.deallocate()
        voices.deallocate()
        queueTimes.deallocate()
        queueIndices.deallocate()
        for cell in [bpm, loop, ratioMillionths, accent, downbeat, transpose, pausedFlag, finishedFlag, written, read] {
            cell.destroy()
        }
    }

    // MARK: Controlling thread

    public func apply(_ settings: PlaybackSettings) {
        bpm.value = max(1, settings.bpm)
        loop.value = settings.loop ? 1 : 0
        ratioMillionths.value = Int((settings.swingRatio * 1_000_000).rounded())
        accent.value = settings.accent
        downbeat.value = settings.downbeat
        transpose.value = settings.transpose
    }

    /// While true the sound fades out and the sequencer holds its place.
    public var isPaused: Bool {
        get { pausedFlag.value != 0 }
        set { pausedFlag.value = newValue ? 1 : 0 }
    }

    /// True once a phrase that does not loop has played out.
    public var isFinished: Bool { finishedFlag.value != 0 }

    /// The latest note that started at or before `time` (in `render`'s time units) and has not been
    /// reported yet, as an index into the notes; nil if there is none.
    public func noteHeard(by time: UInt64) -> Int? {
        var latest: Int?
        var next = read.value
        while next < written.value, queueTimes[next % Self.queueSize] <= time {
            latest = queueIndices[next % Self.queueSize]
            next += 1
        }
        read.value = next
        return latest
    }

    // MARK: Audio thread

    /// Fills `output` with the next stretch of mono audio. `time` is when its first frame is played,
    /// in units of which there are `ticksPerFrame` in a frame.
    public func render(into output: UnsafeMutableBufferPointer<Float>, time: UInt64, ticksPerFrame: Double) {
        output.initialize(repeating: 0)
        let count = output.count
        let paused = isPaused
        defer { frame += count }
        if paused {
            nextStart += count  // hold the schedule so resuming continues in place
            if fade <= 0 { return }  // fully faded: voices stay frozen
        }

        while !paused, scheduling, nextStart < frame + count {
            startNote(offset: max(0, nextStart - frame), time: time, ticksPerFrame: ticksPerFrame)
        }

        var anyActive = false
        for v in 0..<voices.count where voices[v].active {
            mix(&voices[v], into: output)
            anyActive = anyActive || voices[v].active
        }

        let target: Float = paused ? 0 : 1
        let step = Float(1 / (Self.pauseFadeSeconds * Self.sampleRate))
        for i in 0..<count {
            fade = fade < target ? min(target, fade + step) : max(target, fade - step)
            output[i] = min(1, max(-1, output[i] * fade))
        }

        if !scheduling && !anyActive { finishedFlag.value = 1 }
    }

    private func startNote(offset: Int, time: UInt64, ticksPerFrame: Double) {
        let index = nextIndex
        let midi = min(127, max(0, notes[index] + transpose.value))
        let sample = bank.nearest(midi)
        let ratio = Double(ratioMillionths.value) / 1_000_000
        let velocity = noteVelocity(index: index, ratio: ratio, accent: accent.value, downbeat: downbeat.value)
        let beats = advanceFraction(index: index, count: notes.count, ratio: ratio)
        let length = max(1, Int(beats * 60 / Double(bpm.value) * Self.sampleRate))

        // Slots are reused in order, so when all are busy the oldest note gives way.
        voices[nextVoice] = Voice(
            data: sample.data,
            rate: pow(2, Double(midi - sample.midi) / 12),
            gain: 0.6 * Float(velocity) / Float(baseVelocity) * bank.gain,
            delay: offset,
            gate: releaseFrames == nil ? Int.max : length,
            release: releaseFrames ?? 1,
            active: true
        )
        nextVoice = (nextVoice + 1) % voices.count

        let slot = written.value
        if slot - read.value < Self.queueSize {  // drop highlights rather than overrun a stalled reader
            queueTimes[slot % Self.queueSize] = time &+ UInt64(Double(offset) * ticksPerFrame)
            queueIndices[slot % Self.queueSize] = index
            written.value = slot + 1
        }

        nextStart += length
        nextIndex += 1
        if nextIndex == notes.count {
            if loop.value != 0 { nextIndex = 0 } else { scheduling = false }
        }
    }

    private func mix(_ voice: inout Voice, into output: UnsafeMutableBufferPointer<Float>) {
        var i = voice.delay
        voice.delay = 0
        while i < output.count {
            let p = Int(voice.position)
            if p >= voice.data.count - 1 {
                voice.active = false
                return
            }
            var envelope: Float = 1
            if voice.age > voice.gate {
                envelope = 1 - Float(voice.age - voice.gate) / Float(voice.release)
                if envelope <= 0 {
                    voice.active = false
                    return
                }
            }
            let f = Float(voice.position - Double(p))
            let value = Float(voice.data[p]) * (1 - f) + Float(voice.data[p + 1]) * f
            output[i] += value * voice.gain * envelope / 32768
            voice.position += voice.rate
            voice.age += 1
            i += 1
        }
    }
}

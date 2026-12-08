import Foundation

/// The recorded notes of one instrument, in memory that never moves, so the audio thread can read it.
public final class SampleBank: @unchecked Sendable {
    struct Sample {
        let midi: Int
        let data: UnsafeMutableBufferPointer<Int16>
    }

    let samples: UnsafeMutableBufferPointer<Sample>
    /// Evens out the loudness between instruments.
    public let gain: Float

    /// `recordings`: 44.1 kHz mono 16-bit samples, keyed by the MIDI note they were recorded at.
    public init(recordings: [Int: [Int16]], gain: Float = 1) {
        self.gain = gain
        let list = recordings.sorted { $0.key < $1.key }.map { midi, pcm in
            let data = UnsafeMutableBufferPointer<Int16>.allocate(capacity: pcm.count)
            _ = data.initialize(from: pcm)
            return Sample(midi: midi, data: data)
        }
        samples = .allocate(capacity: list.count)
        _ = samples.initialize(from: list)
    }

    /// Loads a folder of raw little-endian `<midi>.pcm` files.
    public static func loadPCM(directory: URL) throws -> SampleBank {
        var recordings: [Int: [Int16]] = [:]
        for url in try FileManager.default.contentsOfDirectory(at: directory, includingPropertiesForKeys: nil) {
            guard url.pathExtension == "pcm", let midi = Int(url.deletingPathExtension().lastPathComponent) else {
                continue
            }
            let bytes = try Data(contentsOf: url)
            recordings[midi] = bytes.withUnsafeBytes { raw in
                (0..<raw.count / 2).map { Int16(littleEndian: raw.loadUnaligned(fromByteOffset: $0 * 2, as: Int16.self)) }
            }
        }
        return SampleBank(recordings: recordings)
    }

    public var isEmpty: Bool { samples.isEmpty }
    public var notes: [Int] { samples.map(\.midi) }

    /// The recording closest in pitch (the lower one on a tie). Allocation-free. Needs a non-empty bank.
    func nearest(_ midi: Int) -> Sample {
        var best = samples[0]
        for i in 1..<samples.count where abs(samples[i].midi - midi) < abs(best.midi - midi) {
            best = samples[i]
        }
        return best
    }

    deinit {
        for sample in samples { sample.data.deallocate() }
        samples.deallocate()
    }
}

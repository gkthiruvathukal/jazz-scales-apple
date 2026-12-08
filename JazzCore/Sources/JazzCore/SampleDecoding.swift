import AVFoundation

/// Loudness of the Splendid piano (median RMS of the first half second); the other sounds are matched to it.
let referenceRMS = 0.146
/// Highest level (fraction of full scale) a boosted sample may reach, so matching loudness can't clip.
let peakCeiling = 0.9

/// Some FluidR3 recordings above an instrument's range are digital silence (below about -60 dBFS).
func isSilent(_ pcm: [Int16]) -> Bool { !pcm.contains { $0 >= 33 || $0 <= -33 } }

/// Gain that brings samples with the given median RMS to `referenceRMS`, limited so that the loudest
/// sample (`peak`, fraction of full scale) stays under `peakCeiling`.
func loudnessGain(medianRMS: Double, peak: Double) -> Double {
    if medianRMS <= 1e-6 || peak <= 1e-6 { return 1 }
    return min(min(16, max(0.25, referenceRMS / medianRMS)), peakCeiling / peak)
}

/// MP3 encoders pad the start with silence, which would make notes late. At most 0.1 s is removed.
func trimLeadingSilence(_ pcm: [Int16]) -> [Int16] {
    let limit = min(pcm.count, 4410)
    let start = pcm.prefix(limit).firstIndex { $0 >= 33 || $0 <= -33 } ?? limit
    return Array(pcm.dropFirst(start))
}

private struct UnsupportedAudio: Error {}

/// Decodes a 44.1 kHz audio file to mono 16-bit samples.
func decodeMono(_ url: URL) throws -> [Int16] {
    let file = try AVAudioFile(forReading: url)
    let format = file.processingFormat
    guard format.sampleRate == Sequencer.sampleRate,
        let buffer = AVAudioPCMBuffer(pcmFormat: format, frameCapacity: AVAudioFrameCount(file.length))
    else { throw UnsupportedAudio() }
    try file.read(into: buffer)
    guard let channels = buffer.floatChannelData else { throw UnsupportedAudio() }
    let channelCount = Int(format.channelCount)
    return (0..<Int(buffer.frameLength)).map { frame in
        var sum: Float = 0
        for c in 0..<channelCount { sum += channels[c][frame] }
        return Int16(max(-1, min(1, sum / Float(channelCount))) * 32767)
    }
}

extension SampleBank {
    /// Loads a folder of `<midi>.mp3` files, leaving out silent ones and matching loudness to the piano.
    /// `progress` gets the fraction decoded, 0 to 1.
    public static func loadMP3(directory: URL, progress: (Double) -> Void = { _ in }) throws -> SampleBank {
        let files = try FileManager.default.contentsOfDirectory(at: directory, includingPropertiesForKeys: nil)
            .filter { $0.pathExtension == "mp3" }
        var recordings: [Int: [Int16]] = [:]
        for (i, url) in files.enumerated() {
            try Task.checkCancellation()
            guard let midi = Int(url.deletingPathExtension().lastPathComponent) else { continue }
            let pcm = try decodeMono(url)
            if !isSilent(pcm) { recordings[midi] = trimLeadingSilence(pcm) }
            progress(Double(i + 1) / Double(files.count))
        }
        let levels = recordings.values.map { pcm in
            let head = pcm.prefix(Int(Sequencer.sampleRate / 2))
            return (head.reduce(0.0) { $0 + pow(Double($1) / 32768, 2) } / Double(max(1, head.count))).squareRoot()
        }.sorted()
        let peak = recordings.values.map { $0.reduce(0) { max($0, abs(Int($1))) } }.max() ?? 0
        let gain = loudnessGain(
            medianRMS: levels.isEmpty ? 0 : levels[levels.count / 2], peak: Double(peak) / 32768)
        return SampleBank(recordings: recordings, gain: Float(gain))
    }
}

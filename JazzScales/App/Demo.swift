#if DEBUG
// A scripted tour for `tools/make-demo-video.py`. Settings change through the same saved values the
// screen uses, and the app records its own audio output.
import AVFoundation
import SwiftUI

extension Notification.Name { static let demo = Notification.Name("demo") }

/// Lets the tour wait for a sound to load, which can take a long time on a slow build machine.
@MainActor
enum DemoStatus {
    static var loading = true
}

/// Keeps every buffer the app sends to the output, stamped with when it plays.
final class DemoCapture: @unchecked Sendable {
    static let shared = DemoCapture()
    /// "full" or "quick" when launched with `-demo <mode>`.
    static var mode: String? { UserDefaults.standard.string(forKey: "demo") }
    private let lock = NSLock()
    private var chunks: [(time: UInt64, left: [Float], rate: Double)] = []

    func install(_ engine: AVAudioEngine) {
        engine.mainMixerNode.installTap(onBus: 0, bufferSize: 4096, format: nil) { [self] buffer, when in
            let samples = Array(UnsafeBufferPointer(start: buffer.floatChannelData![0], count: Int(buffer.frameLength)))
            lock.lock()
            chunks.append((when.hostTime, samples, buffer.format.sampleRate))
            lock.unlock()
        }
    }

    func write(start: UInt64, seconds: Double, to url: URL) throws {
        lock.lock()
        defer { lock.unlock() }
        let rate = chunks.first?.rate ?? 44100
        var all = [Float](repeating: 0, count: Int(seconds * rate))
        var end = 0
        for chunk in chunks {
            var at = Int((AVAudioTime.seconds(forHostTime: chunk.time) - AVAudioTime.seconds(forHostTime: start)) * rate)
            if abs(at - end) < 2048 { at = end }  // keep contiguous buffers seamless
            for (i, v) in chunk.left.enumerated() where at + i >= 0 && at + i < all.count { all[at + i] = v }
            end = at + chunk.left.count
        }
        let format = AVAudioFormat(standardFormatWithSampleRate: rate, channels: 1)!
        let buffer = AVAudioPCMBuffer(pcmFormat: format, frameCapacity: AVAudioFrameCount(all.count))!
        buffer.frameLength = buffer.frameCapacity
        all.withUnsafeBufferPointer { buffer.floatChannelData![0].update(from: $0.baseAddress!, count: all.count) }
        try AVAudioFile(forWriting: url, settings: format.settings).write(from: buffer)
    }
}

@MainActor
func runDemo() async {
    guard let mode = DemoCapture.mode else { return }
    let d = UserDefaults.standard
    let startHost = mach_absolute_time()
    let startDate = Date()
    func set(_ values: [String: Any]) { for (k, v) in values { d.set(v, forKey: k) } }
    func wait(_ s: Double) async { try? await Task.sleep(for: .seconds(s)) }
    func send(_ c: String, _ value: String = "") {
        NotificationCenter.default.post(name: .demo, object: c, userInfo: ["value": value])
    }
    func ready() async {
        for _ in 0..<600 where DemoStatus.loading { await wait(0.2) }  // two minutes at most
    }
    func play(_ s: Double) async {
        await ready()
        send("play")
        await wait(s)
    }
    func step(_ caption: String, _ values: [String: Any] = [:], settle: Double = 1.5) async {
        send("caption", caption)
        set(values)
        await wait(settle)
    }

    await wait(7)  // splash, then terms
    set(["acceptedTerms": 1])
    await wait(0.5)  // the main screen has to exist before it can show a caption
    if mode == "quick" {
        await step("C major on the grand piano", settle: 2)
        await play(6)
        send("stop")
        await step("Vibraphone", ["instrument": "vibraphone"], settle: 3)
        await play(6)
        send("stop")
    } else {
        await step("C major on the grand piano", settle: 2)
        await play(10)
        await step("Pick any key and scale: E♭ Dorian", ["key": "Eb", "scale": "Dorian"])
        await play(8)
        await step("Interval patterns: thirds", ["pattern": "thirds"])
        await play(7)
        await step("Interval patterns: sevenths", ["pattern": "sevenths"])
        await play(6)
        await step("Tempo changes while playing: slower", ["pattern": "steps", "bpm": 70.0])
        await play(6)
        await step("…and faster", ["bpm": 180.0], settle: 5)
        send("tab", "feel")
        await step("Swing feel: triplet", ["bpm": 112.0, "feel": "triplet"], settle: 8)
        await step("Swing feel: dotted", ["feel": "dotted"], settle: 6)
        send("play"); await step("Pause keeps your place", settle: 3)
        send("play"); await step("Resume", settle: 4)
        send("stop"); send("tab", "sound"); set(["feel": "triplet"])
        for (id, name) in [("vibraphone", "Vibraphone"), ("acoustic_bass", "Upright bass"), ("tenor_sax", "Tenor sax"),
                           ("electric_guitar_jazz", "Jazz guitar"), ("muted_trumpet", "Muted trumpet")] {
            send("stop")
            await step("17 instruments: \(name)", ["instrument": id], settle: 2.5)
            await play(6)
        }
        send("stop")
        send("tab", "notation")
        await step("Back to the piano", ["instrument": "piano", "feel": "straight"])
        await step("D♭ altered", ["key": "Db", "scale": "Altered"], settle: 3)
        await step("Show sharps", ["accidentals": "sharps"], settle: 3)
        await step("Show flats", ["accidentals": "flats"], settle: 3)
        await step("One staff line", ["lines": 1], settle: 3)
        await step("Dark theme", ["theme": "dark", "lines": 2, "accidentals": "auto"], settle: 2)
        await play(8)
        send("stop")
        send("about", "show"); await wait(6)
        send("about", "hide")
        await step("Jazz Scales for iOS", ["theme": "system"], settle: 3)

    }

    let docs = URL.documentsDirectory
    let seconds = Date().timeIntervalSince(startDate)
    try! DemoCapture.shared.write(start: startHost, seconds: seconds, to: docs.appending(path: "audio.wav"))
    try! "\(startDate.timeIntervalSince1970)".write(to: docs.appending(path: "done.txt"), atomically: true, encoding: .utf8)
}
#endif

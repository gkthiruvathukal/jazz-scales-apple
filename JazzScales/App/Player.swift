import AVFoundation
import JazzCore
import Observation

enum PlaybackState: Equatable {
    case loading, stopped, playing, paused
    case failed(String)
}

/// Owns the audio engine. Each Play makes a fresh `Sequencer` and source node, so the audio thread
/// never has its notes swapped underneath it.
@MainActor @Observable
final class Player {
    private(set) var state = PlaybackState.loading
    /// The note being heard now, for the highlight.
    private(set) var playingIndex: Int?
    var settings = PlaybackSettings() {
        didSet { sequencer?.apply(settings) }
    }

    @ObservationIgnored private let engine = AVAudioEngine()
    @ObservationIgnored private var bank: SampleBank?
    @ObservationIgnored private var sequencer: Sequencer?
    @ObservationIgnored private var node: AVAudioSourceNode?
    @ObservationIgnored private var ticker: Task<Void, Never>?
    @ObservationIgnored private var observers: [Task<Void, Never>] = []

    func load() async {
        guard bank == nil else { return }
        observeAudioSession()
        let directory = Bundle.main.resourceURL!.appending(path: "piano")
        do {
            bank = try await Task.detached { try SampleBank.loadPCM(directory: directory) }.value
            state = .stopped
        } catch {
            state = .failed("The piano sound could not be loaded.")
        }
    }

    func play(_ midiNotes: [Int]) {
        guard let bank else { return }
        stop()
        let sequencer = Sequencer(notes: midiNotes, bank: bank, settings: settings)
        let node = makeSourceNode(sequencer)
        engine.attach(node)
        engine.connect(node, to: engine.mainMixerNode, format: node.outputFormat(forBus: 0))
        self.sequencer = sequencer
        self.node = node
        guard startEngine() else { return }
        state = .playing
        startTicker()
    }

    func pause() {
        guard state == .playing else { return }
        sequencer?.isPaused = true
        state = .paused
    }

    func resume() {
        guard state == .paused, startEngine() else { return }
        sequencer?.isPaused = false
        state = .playing
    }

    func stop() {
        ticker?.cancel()
        ticker = nil
        engine.stop()
        if let node { engine.detach(node) }
        node = nil
        sequencer = nil
        playingIndex = nil
        if state == .playing || state == .paused { state = .stopped }
    }

    private func startEngine() -> Bool {
        do {
            let session = AVAudioSession.sharedInstance()
            try session.setCategory(.playback)
            try session.setActive(true)
            if !engine.isRunning { try engine.start() }
            return true
        } catch {
            stop()
            return false
        }
    }

    /// Moves the highlight when each note reaches the output, and ends a phrase that doesn't loop.
    private func startTicker() {
        ticker = Task { [weak self] in
            while !Task.isCancelled {
                guard let self, let sequencer = self.sequencer else { return }
                let latency = AVAudioTime.hostTime(forSeconds: AVAudioSession.sharedInstance().outputLatency)
                let now = mach_absolute_time()
                if let index = sequencer.noteHeard(by: now > latency ? now - latency : 0) {
                    self.playingIndex = index
                }
                if sequencer.isFinished {
                    self.stop()
                    return
                }
                try? await Task.sleep(for: .milliseconds(10))
            }
        }
    }

    /// Calls and other apps taking the sound, and headphones being unplugged, pause playback.
    private func observeAudioSession() {
        let center = NotificationCenter.default
        observers = [
            Task { [weak self] in
                for await note in center.notifications(named: AVAudioSession.interruptionNotification) {
                    let raw = note.userInfo?[AVAudioSessionInterruptionTypeKey] as? UInt
                    if raw == AVAudioSession.InterruptionType.began.rawValue { self?.pause() }
                }
            },
            Task { [weak self] in
                for await note in center.notifications(named: AVAudioSession.routeChangeNotification) {
                    let raw = note.userInfo?[AVAudioSessionRouteChangeReasonKey] as? UInt
                    if raw == AVAudioSession.RouteChangeReason.oldDeviceUnavailable.rawValue { self?.pause() }
                }
            },
            // The hardware changed and the engine stopped itself.
            Task { [weak self] in
                for await _ in center.notifications(named: .AVAudioEngineConfigurationChange) {
                    self?.stop()
                }
            },
        ]
    }
}

/// Outside the main actor on purpose: the render block runs on the real-time audio thread.
private func makeSourceNode(_ sequencer: Sequencer) -> AVAudioSourceNode {
    let format = AVAudioFormat(standardFormatWithSampleRate: Sequencer.sampleRate, channels: 1)!
    let ticksPerFrame = Double(AVAudioTime.hostTime(forSeconds: 1)) / Sequencer.sampleRate
    return AVAudioSourceNode(format: format) { _, timestamp, frameCount, audioBufferList in
        let buffers = UnsafeMutableAudioBufferListPointer(audioBufferList)
        guard let data = buffers[0].mData?.assumingMemoryBound(to: Float.self) else { return noErr }
        sequencer.render(
            into: UnsafeMutableBufferPointer(start: data, count: Int(frameCount)),
            time: timestamp.pointee.mHostTime, ticksPerFrame: ticksPerFrame)
        return noErr
    }
}

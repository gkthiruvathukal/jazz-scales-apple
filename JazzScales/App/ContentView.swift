import JazzCore
import SwiftUI

enum Theme: String, CaseIterable {
    case system, light, dark

    var label: String { rawValue.capitalized }

    var interfaceStyle: UIUserInterfaceStyle {
        switch self {
        case .system: .unspecified
        case .light: .light
        case .dark: .dark
        }
    }
}

struct ContentView: View {
    let data: ScaleData

    @AppStorage("key") private var key = "C"
    @AppStorage("scale") private var scale = "Major (Ionian)"
    @AppStorage("pattern") private var patternID = "steps"
    @AppStorage("accidentals") private var accidentals = Accidentals.auto
    @AppStorage("lines") private var lines = 2
    @AppStorage("theme") private var theme = Theme.system
    @AppStorage("bpm") private var bpm = 96.0
    @AppStorage("loop") private var loop = true
    @AppStorage("feel") private var feelID = "straight"
    @AppStorage("accent") private var accent = 20.0
    @AppStorage("downbeat") private var downbeat = 100.0
    @AppStorage("octave") private var octave = 0
    @AppStorage("instrument") private var instrumentID = Instrument.pianoID
    @State private var showAbout = false
    @State private var demoCaption = ""
    @State private var player = Player()
    @State private var tab = Tab.sound
    @Environment(\.scenePhase) private var scenePhase

    private enum Tab: String, CaseIterable {
        case sound, feel, notation
    }

    private var chart: Chart? { data.chart(key: key, scale: scale) }
    private var feel: Feel { Feel.all.first { $0.id == feelID } ?? Feel.all[0] }
    private var settings: PlaybackSettings {
        PlaybackSettings(
            bpm: Int(bpm), loop: loop, swingRatio: feel.ratio, accent: Int(accent), downbeat: Int(downbeat),
            transpose: octave * 12)
    }
    private var instrument: Instrument { Instrument.all.first { $0.id == instrumentID } ?? Instrument.all[0] }
    private var patternIndex: Int { IntervalPattern.all.firstIndex { $0.id == patternID } ?? 0 }

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: 16) {
                    HStack {
                        Picker("Key", selection: $key) {
                            ForEach(data.keys, id: \.self) { Text($0) }
                        }
                        Spacer()
                        Picker("Scale", selection: $scale) {
                            ForEach(groupScales(data.scales)) { group in
                                Section(group.label) {
                                    ForEach(group.scales, id: \.self) { Text($0) }
                                }
                            }
                        }
                    }

                    LabeledContent("Intervals: \(IntervalPattern.all[patternIndex].label)") {
                        Slider(
                            value: Binding(
                                get: { Double(patternIndex) },
                                set: { patternID = IntervalPattern.all[Int($0.rounded())].id }
                            ),
                            in: 0...Double(IntervalPattern.all.count - 1),
                            step: 1
                        )
                        .accessibilityLabel("Interval pattern")
                        .accessibilityValue(IntervalPattern.all[patternIndex].label)
                    }

                    if let chart {
                        let phrase = sequenceForChart(chart, patternID: patternID)
                        StaffView(
                            notes: phrase.notes.map { $0.spelled(accidentals) },
                            labels: phrase.labels,
                            systems: lines,
                            playingIndex: player.playingIndex
                        )
                        .padding(12)
                        .background(.background.secondary, in: RoundedRectangle(cornerRadius: 12))
                    } else {
                        Text("No chart for \(key) \(scale)")
                    }

                    HStack(spacing: 12) {
                        Text("\(Int(bpm)) BPM").monospacedDigit().frame(width: 80, alignment: .leading)
                        Slider(value: $bpm, in: 40...240, step: 1)
                            .accessibilityLabel("Tempo")
                        Toggle("Loop", isOn: $loop).fixedSize()
                    }

                    Picker("Options", selection: $tab) {
                        ForEach(Tab.allCases, id: \.self) { Text($0.rawValue.capitalized) }
                    }
                    .pickerStyle(.segmented)

                    switch tab {
                    case .sound: soundControls
                    case .feel: feelControls
                    case .notation: notationControls
                    }
                }
                .padding(.horizontal)
            }
            .safeAreaInset(edge: .bottom) {
                VStack(spacing: 4) {
                    if !demoCaption.isEmpty {
                        Text(demoCaption).font(.headline).foregroundStyle(.black)
                            .padding(.horizontal, 16).padding(.vertical, 8)
                            .background(.yellow, in: Capsule())
                    }
                    transport
                }
            }
            #if DEBUG
            .onReceive(NotificationCenter.default.publisher(for: .demo)) { runDemoCommand($0) }
            .onChange(of: player.state, initial: true) { DemoStatus.loading = player.state == .loading }
            #endif
            // The chord that matches the scale; the app name isn't needed on screen.
            .navigationTitle(chart?.prettyChord ?? "Jazz Scales")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button("About") { showAbout = true }
                }
                ToolbarItem(placement: .topBarLeading) {
                    Menu {
                        Picker("Theme", selection: $theme) {
                            ForEach(Theme.allCases, id: \.self) { Text($0.label) }
                        }
                    } label: {
                        Label("Theme", systemImage: "circle.lefthalf.filled")
                    }
                }
            }
        }
        .onChange(of: theme, initial: true) { applyTheme() }
        .sheet(isPresented: $showAbout) { AboutView() }
        // Picking an instrument sets a suitable octave for it, which can then be adjusted.
        .onChange(of: instrumentID) { octave = instrument.octave }
        .task(id: instrumentID) {
            await player.load(instrument)
            #if DEBUG
            if ProcessInfo.processInfo.arguments.contains("-autoplay") { playOrPause() }
            if ProcessInfo.processInfo.arguments.contains("-about") { showAbout = true }
            #endif
        }
        .onChange(of: settings, initial: true) { player.settings = settings }
        // A different phrase starts over.
        .onChange(of: [key, scale, patternID]) { player.stop() }
        .onChange(of: scenePhase) {
            if scenePhase == .background { player.pause() }
        }
    }

    #if DEBUG
    private func runDemoCommand(_ command: Notification) {
        let value = command.userInfo?["value"] as? String ?? ""
        switch command.object as? String {
        case "play": playOrPause()
        case "stop": player.stop()
        case "caption": demoCaption = value
        case "tab": tab = Tab(rawValue: value) ?? .sound
        case "about": showAbout = value == "show"
        default: break
        }
    }
    #endif

    private var transport: some View {
        VStack(spacing: 8) {
            if case .failed(let message) = player.state {
                Text(message).foregroundStyle(.red)
            }
            HStack(spacing: 16) {
                if player.state == .playing || player.state == .paused {
                    Button("Stop", systemImage: "stop.fill") { player.stop() }
                        .buttonStyle(.bordered)
                }
                Button(action: playOrPause) {
                    switch player.state {
                    case .loading:
                        HStack {
                            ProgressView()
                            Text("Loading…")
                        }
                    case .playing: Label("Pause", systemImage: "pause.fill")
                    case .paused: Label("Resume", systemImage: "play.fill")
                    case .stopped, .failed: Label("Play", systemImage: "play.fill")
                    }
                }
                .buttonStyle(.borderedProminent)
                .disabled(player.state != .stopped && player.state != .playing && player.state != .paused)
            }
            .controlSize(.large)
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, 8)
        .background(.bar)
    }

    private func playOrPause() {
        switch player.state {
        case .playing: player.pause()
        case .paused: player.resume()
        case .stopped:
            if let chart { player.play(sequenceForChart(chart, patternID: patternID).notes.map(\.midi)) }
        case .loading, .failed: break
        }
    }

    @ViewBuilder private var soundControls: some View {
        LabeledContent("Instrument") {
            Picker("Instrument", selection: $instrumentID) {
                ForEach(Instrument.groups, id: \.self) { group in
                    Section(group) {
                        ForEach(Instrument.all.filter { $0.group == group }) { Text($0.label).tag($0.id) }
                    }
                }
            }
        }
        if player.state == .loading {
            ProgressView(value: player.loadProgress).accessibilityLabel("Loading the instrument")
        }
        Stepper("Octave: \(octave > 0 ? "+" : "")\(octave)", value: $octave, in: -3...3)
    }

    @ViewBuilder private var feelControls: some View {
        LabeledContent("Feel") {
            Picker("Feel", selection: $feelID) {
                ForEach(Feel.all) { Text($0.label).tag($0.id) }
            }
        }
        LabeledContent("Off-beat accent: \(Int(accent))") {
            Slider(value: $accent, in: 0...60, step: 1).accessibilityLabel("Off-beat accent")
        }
        .disabled(feel.ratio <= 1)
        LabeledContent("Down-beat level: \(Int(downbeat))") {
            Slider(value: $downbeat, in: 30...120, step: 1).accessibilityLabel("Down-beat level")
        }
        .disabled(feel.ratio <= 1)
    }

    @ViewBuilder private var notationControls: some View {
        LabeledContent("Accidentals") {
            Picker("Accidentals", selection: $accidentals) {
                ForEach(Accidentals.allCases, id: \.self) { Text($0.label) }
            }
            .pickerStyle(.segmented)
            .fixedSize()
        }
        LabeledContent("Staff lines") {
            Picker("Staff lines", selection: $lines) {
                ForEach([1, 2], id: \.self) { Text("\($0)") }
            }
            .pickerStyle(.segmented)
            .fixedSize()
        }
    }

    /// Set on the windows: `preferredColorScheme(nil)` does not reliably return to the system's choice.
    private func applyTheme() {
        for case let scene as UIWindowScene in UIApplication.shared.connectedScenes {
            for window in scene.windows { window.overrideUserInterfaceStyle = theme.interfaceStyle }
        }
    }
}

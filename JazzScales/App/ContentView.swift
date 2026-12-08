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

    private var chart: Chart? { data.chart(key: key, scale: scale) }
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
                            systems: lines
                        )
                        .padding(12)
                        .background(.background.secondary, in: RoundedRectangle(cornerRadius: 12))
                    } else {
                        Text("No chart for \(key) \(scale)")
                    }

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
                .padding(.horizontal)
            }
            // The chord that matches the scale; the app name isn't needed on screen.
            .navigationTitle(chart?.prettyChord ?? "Jazz Scales")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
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
    }

    /// Set on the windows: `preferredColorScheme(nil)` does not reliably return to the system's choice.
    private func applyTheme() {
        for case let scene as UIWindowScene in UIApplication.shared.connectedScenes {
            for window in scene.windows { window.overrideUserInterfaceStyle = theme.interfaceStyle }
        }
    }
}

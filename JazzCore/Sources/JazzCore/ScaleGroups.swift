public struct ScaleGroup: Identifiable, Sendable {
    public let label: String
    public let scales: [String]

    public var id: String { label }
}

// Scale families, in the order of the web app's SCALE_GROUPS (`main.ts`).
private let scaleFamilies: [(label: String, scales: [String])] = [
    ("Major scale modes", [
        "Major (Ionian)", "Dorian", "Phrygian", "Lydian", "Dominant 7th (Mixolydian)",
        "Natural Minor (Aeolian)", "Locrian",
    ]),
    ("Melodic minor modes", [
        "Melodic Minor (Jazz)", "Dorian b2", "Lydian Augmented", "Lydian Dominant", "Mixolydian b6",
        "Half-Dim #2 (Locrian ♮2)", "Altered",
    ]),
    ("Harmonic minor modes", ["Harmonic Minor"]),
]

/// `scales` under family headings; any scale without a family goes to "Other scales", so none is dropped.
public func groupScales(_ scales: [String]) -> [ScaleGroup] {
    let families = scaleFamilies.map { ScaleGroup(label: $0.label, scales: $0.scales.filter(scales.contains)) }
    let grouped = Set(families.flatMap(\.scales))
    let others = ScaleGroup(label: "Other scales", scales: scales.filter { !grouped.contains($0) })
    return (families + [others]).filter { !$0.scales.isEmpty }
}

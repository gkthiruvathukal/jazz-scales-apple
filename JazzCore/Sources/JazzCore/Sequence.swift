public struct IntervalPattern: Identifiable, Hashable, Sendable {
    public let id: String
    public let label: String
    public let skip: Int

    public static let all: [IntervalPattern] = [
        .init(id: "steps", label: "Steps", skip: 1),
        .init(id: "seconds", label: "Seconds", skip: 1),
        .init(id: "thirds", label: "Thirds", skip: 2),
        .init(id: "fourths", label: "Fourths", skip: 3),
        .init(id: "fifths", label: "Fifths", skip: 4),
        .init(id: "sixths", label: "Sixths", skip: 5),
        .init(id: "sevenths", label: "Sevenths", skip: 6),
    ]
}

/// The notes to play, with the label shown under each. (Not `Sequence`, which Swift already uses.)
public struct Phrase: Sendable {
    public let notes: [Note]
    public let labels: [String]
}

/// Port of `sequence.ts`: a two-measure (16 eighth-note) phrase that loops cleanly.
/// An unknown `patternID` falls back to steps.
public func sequenceForChart(_ chart: Chart, patternID: String) -> Phrase {
    let pattern = IntervalPattern.all.first { $0.id == patternID } ?? IntervalPattern.all[0]

    // Drop a trailing octave duplicate (C..C5); octatonics have none.
    var degrees = chart.notes
    if degrees.count > 1, degrees[degrees.count - 1].midi == degrees[0].midi + 12 {
        degrees.removeLast()
    }
    let m = degrees.count
    func wrap(_ d: Int) -> Int { ((d % m) + m) % m }
    func degreeNote(_ d: Int) -> Note {
        let octave = (d - wrap(d)) / m  // floored division
        var note = degrees[wrap(d)]
        note.octave += octave
        note.midi += 12 * octave
        return note
    }

    let k = pattern.skip
    let indices: [Int] =
        if pattern.id == "steps" {
            Array(0...8) + (1...7).reversed()
        } else if pattern.id == "seconds" {
            (0...7).flatMap { [$0, $0 - 1] }
        } else if m >= 5 {
            [0, 1, 2, 3, 4, 3, 2, 1].flatMap { [$0, $0 + k] }
        } else {
            (0..<8).flatMap { [$0, $0 + k] }
        }

    let labels: [String] =
        if pattern.id == "steps" {
            indices.indices.map { i in
                guard i > 0 else { return "-" }
                let step = min(indices[i - 1], indices[i]) % m
                return chart.intervals.indices.contains(step) ? chart.intervals[step] : ""
            }
        } else {
            indices.map { String(wrap($0) + 1) }
        }

    return Phrase(notes: indices.map(degreeNote), labels: labels)
}

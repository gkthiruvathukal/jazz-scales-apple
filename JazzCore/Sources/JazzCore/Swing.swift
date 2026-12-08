/// Swing feel presets: long:short ratio of an eighth-note pair (after Ethan Iverson's "Take a Swing at It").
public struct Feel: Identifiable, Hashable, Sendable {
    public let id: String
    public let label: String
    public let ratio: Double

    public static let all: [Feel] = [
        .init(id: "straight", label: "Straight (1:1)", ratio: 1),
        .init(id: "5-based", label: "5-based (3:2)", ratio: 3.0 / 2),
        .init(id: "triplet", label: "Triplet (2:1)", ratio: 2),
        .init(id: "dotted", label: "Dotted (3:1)", ratio: 3),
        .init(id: "7-based", label: "7-based (4:3)", ratio: 4.0 / 3),
        .init(id: "9-based", label: "9-based (5:4)", ratio: 5.0 / 4),
    ]
}

public let baseVelocity = 100

/// Fraction of a beat from the onset of eighth `index` to the next onset. Eighths come in pairs that
/// share a beat: the down-beat note is `index` even, the off-beat note odd. `ratio` is the long:short
/// ratio of the pair (1 straight, 2 triplet feel). The down-beat takes `ratio/(ratio+1)` of the beat
/// and the off-beat the rest, so a pair always adds up to exactly one beat. A lone final down-beat
/// (odd `count`) takes its whole beat, so a loop snaps to a beat boundary.
public func advanceFraction(index: Int, count: Int, ratio: Double) -> Double {
    let long = ratio > 1 ? ratio / (ratio + 1) : 0.5
    let offBeat = index % 2 == 1
    if index == count - 1 && !offBeat { return 1 }
    return offBeat ? 1 - long : long
}

/// MIDI velocity of eighth `index`. Straight playback is uniform; when swung the down-beat is
/// `downbeat` and the off-beat is `accent` louder (capped at 127), as in the web app.
public func noteVelocity(index: Int, ratio: Double, accent: Int, downbeat: Int) -> Int {
    if ratio <= 1 { return baseVelocity }
    return index % 2 == 1 ? min(127, downbeat + accent) : downbeat
}

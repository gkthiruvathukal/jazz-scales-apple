import Foundation

/// A note name as written: letter plus accidental.
public struct Spelling: Hashable, Sendable {
    public var letter: String      // "C"..."B"
    public var accidental: String  // "", "#", "b"

    public init(letter: String, accidental: String) {
        self.letter = letter
        self.accidental = accidental
    }
}

/// Which spelling to show for black-key notes. Playback is unaffected.
public enum Accidentals: String, CaseIterable, Sendable {
    case auto, sharps, flats

    public var label: String { rawValue.capitalized }
}

/// One spelled note, mirroring an entry of `scales.json` (exported by the Python/Abjad model).
public struct Note: Hashable, Sendable, Decodable {
    public var spelling: Spelling
    public var octave: Int
    public var midi: Int
    // Enharmonic alternates. Only black keys differ (no B#/Cb or double accidentals in the data),
    // so the octave is the same in every spelling.
    public var sharp: Spelling
    public var flat: Spelling

    private enum CodingKeys: String, CodingKey {
        case name, accidental, octave, midi
        case sharpName = "sharp_name", sharpAccidental = "sharp_accidental"
        case flatName = "flat_name", flatAccidental = "flat_accidental"
    }

    public init(from decoder: any Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        func decodeSpelling(_ name: CodingKeys, _ accidental: CodingKeys) throws -> Spelling {
            Spelling(
                letter: try c.decode(String.self, forKey: name),
                accidental: try c.decode(String.self, forKey: accidental)
            )
        }
        spelling = try decodeSpelling(.name, .accidental)
        sharp = try decodeSpelling(.sharpName, .sharpAccidental)
        flat = try decodeSpelling(.flatName, .flatAccidental)
        octave = try c.decode(Int.self, forKey: .octave)
        midi = try c.decode(Int.self, forKey: .midi)
    }

    public func spelled(_ preference: Accidentals) -> Note {
        var note = self
        switch preference {
        case .auto: break
        case .sharps: note.spelling = sharp
        case .flats: note.spelling = flat
        }
        return note
    }
}

public struct Chart: Sendable, Decodable {
    public let key: String
    public let scale: String
    public let chord: String  // chord symbol that matches the scale, e.g. "Dbm7b5"
    public let intervals: [String]
    public let notes: [Note]

    /// Chord symbol for display: root accidentals and alterations (b5, #11) use ♭ and ♯.
    public var prettyChord: String {
        chord
            .replacingOccurrences(of: "(?<=^[A-G])b", with: "♭", options: .regularExpression)
            .replacingOccurrences(of: "b(?=\\d)", with: "♭", options: .regularExpression)
            .replacingOccurrences(of: "#", with: "♯")
    }
}

public struct ScaleData: Sendable, Decodable {
    public let keys: [String]
    public let scales: [String]
    public let charts: [Chart]

    private enum CodingKeys: String, CodingKey { case keys, scales, charts }
    private struct Scale: Decodable { let name: String }

    public init(from decoder: any Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        keys = try c.decode([String].self, forKey: .keys)
        scales = try c.decode([Scale].self, forKey: .scales).map(\.name)
        charts = try c.decode([Chart].self, forKey: .charts)
    }

    /// Parses the contents of `scales.json`.
    public static func parse(_ data: Data) throws -> ScaleData {
        try JSONDecoder().decode(ScaleData.self, from: data)
    }

    public func chart(key: String, scale: String) -> Chart? {
        charts.first { $0.key == key && $0.scale == scale }
    }
}

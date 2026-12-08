/// A playable sound. `octave` is the default playback transposition (basses drop two octaves, low horns
/// one), since the notation sits in the treble staff. `releaseSeconds` is how quickly a note fades once
/// its duration is over; nil means it rings out (the pianos). Mirrors the web app's list (`main.ts`).
public struct Instrument: Identifiable, Hashable, Sendable {
    public let id: String
    public let label: String
    public let group: String
    public let octave: Int
    public let releaseSeconds: Double?

    public static let pianoID = "piano"
    /// The bundled piano is raw PCM; every other instrument is a folder of MP3 samples.
    public var isPiano: Bool { id == Self.pianoID }

    private init(_ id: String, _ label: String, _ group: String, _ octave: Int, _ releaseSeconds: Double?) {
        self.id = id
        self.label = label
        self.group = group
        self.octave = octave
        self.releaseSeconds = releaseSeconds
    }

    public static let groups = ["Keys & Mallets", "Guitar", "Bass", "Horns & Winds"]

    // Keep the non-piano ids in sync with tools/extract-gm-samples.mjs.
    public static let all: [Instrument] = [
        .init(pianoID, "Grand Piano (Splendid)", "Keys & Mallets", 0, nil),
        .init("acoustic_grand_piano", "Acoustic Grand Piano", "Keys & Mallets", 0, nil),
        .init("electric_piano_1", "Electric Piano", "Keys & Mallets", 0, 0.25),
        .init("vibraphone", "Vibraphone", "Keys & Mallets", 0, 0.5),
        .init("marimba", "Marimba", "Keys & Mallets", 0, 0.2),
        .init("acoustic_guitar_nylon", "Nylon Guitar", "Guitar", 0, 0.2),
        .init("electric_guitar_jazz", "Jazz Guitar", "Guitar", 0, 0.15),
        .init("acoustic_bass", "Upright Bass", "Bass", -2, 0.12),
        .init("electric_bass_finger", "Electric Bass", "Bass", -2, 0.12),
        .init("fretless_bass", "Fretless Bass", "Bass", -2, 0.12),
        .init("trumpet", "Trumpet", "Horns & Winds", 0, 0.08),
        .init("muted_trumpet", "Muted Trumpet", "Horns & Winds", 0, 0.08),
        .init("trombone", "Trombone", "Horns & Winds", -1, 0.08),
        .init("alto_sax", "Alto Sax", "Horns & Winds", 0, 0.08),
        .init("tenor_sax", "Tenor Sax", "Horns & Winds", -1, 0.08),
        .init("flute", "Flute", "Horns & Winds", 0, 0.08),
        .init("clarinet", "Clarinet", "Horns & Winds", 0, 0.08),
    ]
}

# Architecture

Only the music logic (`JazzCore`) exists so far. There is no app, screen or audio yet.

## What exists: `JazzCore`

A local Swift package with no UI or audio dependencies. Its tests run on the Mac with
`swift test --package-path JazzCore` and read the app's `scales.json` and the fixtures in place.

```mermaid
classDiagram
    ScaleData *-- Chart
    Chart *-- Note
    Note *-- Spelling
    Phrase *-- Note
    Chart ..> Phrase : sequenceForChart
    IntervalPattern ..> Phrase : chooses the shape
    class ScaleData {
        keys
        scales
        charts
    }
    class Chart {
        key
        scale
        chord
        intervals
        notes
    }
    class Note {
        spelling
        sharp
        flat
        octave
        midi
    }
    class Phrase {
        notes
        labels
    }
```

| File | Holds |
| --- | --- |
| `ScaleData.swift` | Loading `scales.json`, notes, accidental choice, chord symbol display |
| `Sequence.swift` | Interval patterns and `sequenceForChart` |
| `Swing.swift` | Swing feels, eighth-note timing and velocity |
| `ScaleGroups.swift` | Scale families |

## Proposed app design (not built)

```mermaid
flowchart LR
    screen["<b>SwiftUI screen</b><br>your choices"]
    data[("scales.json")]
    core["<b>JazzCore</b><br>builds the phrase"]
    sounds[("Instrument<br>samples")]
    player["<b>Player</b><br>AVAudioEngine"]
    notation["<b>Notation</b><br>Canvas"]

    screen --> core
    data --> core
    core --> notation
    core --> player
    sounds --> player
    player -- "note now heard" --> notation
```

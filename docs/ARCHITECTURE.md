# Architecture

The music logic (`JazzCore`) and a notation screen exist. There is no audio yet.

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

## What exists: the app (`JazzScales/App`)

```mermaid
flowchart LR
    json[("scales.json")] --> app["JazzScalesApp<br>loads the data"]
    app --> view["ContentView<br>controls, saved settings, theme"]
    view -- "chart and pattern" --> core["JazzCore<br>sequenceForChart"]
    core -- "phrase" --> view
    view -- "spelled notes and labels" --> staff["StaffView<br>Canvas and Bravura"]
```

The Xcode project is generated from `project.yml`. Choices are saved with `@AppStorage`.

## Proposed app design (player not built)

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

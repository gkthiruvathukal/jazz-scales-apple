# Architecture

The music logic and sequencer (`JazzCore`), the main screen and piano playback exist.

## What exists: `JazzCore`

A local Swift package with no UI or audio framework dependencies. Its tests run on the Mac with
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
| `SampleBank.swift` | Instrument recordings in fixed memory |
| `Sequencer.swift` | Note scheduling and mixing for one run of Play; queue of notes to highlight |
| `CAtomics` (C) | Atomics for sharing values with the audio thread (Swift's need iOS 18) |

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

## Playback

`Player` (main actor) owns `AVAudioEngine`. Each Play makes a new `Sequencer` and `AVAudioSourceNode`.

```mermaid
sequenceDiagram
    participant V as ContentView
    participant P as Player (main thread)
    participant S as Sequencer
    participant A as Audio thread
    V->>P: play(notes)
    P->>S: create
    P->>A: attach source node, start engine
    loop every buffer
        A->>S: render
    end
    V->>P: settings changed
    P->>S: apply (atomics)
    loop every 10 ms
        P->>S: noteHeard(by: now - output latency)
        S-->>P: note index
        P-->>V: highlight
    end
```

The render path does not allocate, lock or read files.

```mermaid
stateDiagram-v2
    [*] --> loading
    loading --> stopped
    loading --> failed
    stopped --> playing: Play
    playing --> paused: Pause, interruption, background
    paused --> playing: Resume
    playing --> stopped: Stop, end of phrase, new phrase
    paused --> stopped: Stop, new phrase
```

# Architecture

**No code exists yet.** The diagram below is the *proposed* design. Once code exists, replace it with
models of the app as it is: components and data flow, playback sequence, transport states and domain
model, as in the Android project's `docs/ARCHITECTURE.md`.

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

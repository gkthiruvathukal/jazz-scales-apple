# Jazz Scales for iOS

A native iOS app for practicing jazz scales, written in Swift and SwiftUI. It is the iOS counterpart of
[Jazz Scales for Android](https://github.com/gkthiruvathukal/jazz-scales-android) and the
[web app](https://jazz-scales.gkt.sh/).

> **Status: early development.** Scales show as notation and play on the Grand Piano. The other instruments, intro and About are not built. See [docs/PLAN.md](docs/PLAN.md) and
> [TODO.md](TODO.md).

| Two staff lines, light | One staff line, dark |
| --- | --- |
| <img src="docs/screenshots/main-light.png" width="300" alt="C major scale in steps on two staff lines"> | <img src="docs/screenshots/one-line-dark.png" width="300" alt="D-flat altered scale in sevenths on one staff line, dark theme"> |

<img src="docs/screenshots/playing.png" width="300" alt="Playback with the current note highlighted">

## How it behaves

- Play, Pause/Resume and Stop. The note you hear is highlighted.
- Tempo, loop, feel, accent and octave can change while playing.
- Changing key, scale or interval pattern stops playback.
- A call, unplugging headphones or leaving the app pauses it.

## Build

Needs Xcode and [XcodeGen](https://github.com/yonaskolb/XcodeGen) (`brew install xcodegen`).

```sh
xcodegen
open JazzScales.xcodeproj
```

To run on a device, put `DEVELOPMENT_TEAM = <your team ID>` in `Local.xcconfig`.

## Overview

Details are in [docs/ARCHITECTURE.md](docs/ARCHITECTURE.md).

```mermaid
flowchart LR
    screen["<b>SwiftUI screen</b><br>your choices"]
    data[("scales.json")]
    core["<b>JazzCore</b><br>phrase, timing, mixing"]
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

## Tests

```sh
swift test --package-path JazzCore
```

## License

Copyright © 2026 George K. Thiruvathukal. The code is released under the [MIT License](LICENSE).
Bundled third-party assets are listed in [NOTICE.md](NOTICE.md).

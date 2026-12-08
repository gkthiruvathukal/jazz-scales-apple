# Jazz Scales for iOS

A native iOS app for practicing jazz scales, written in Swift and SwiftUI. It is the iOS counterpart of
[Jazz Scales for Android](https://github.com/gkthiruvathukal/jazz-scales-android) and the
[web app](https://jazz-scales.gkt.sh/).

> **Status: early development.** The app shows scales as notation. It does not play sound yet. See [docs/PLAN.md](docs/PLAN.md) and
> [TODO.md](TODO.md).

| Two staff lines, light | One staff line, dark |
| --- | --- |
| <img src="docs/screenshots/main-light.png" width="300" alt="C major scale in steps on two staff lines"> | <img src="docs/screenshots/one-line-dark.png" width="300" alt="D-flat altered scale in sevenths on one staff line, dark theme"> |

## Build

Needs Xcode and [XcodeGen](https://github.com/yonaskolb/XcodeGen) (`brew install xcodegen`).

```sh
xcodegen
open JazzScales.xcodeproj
```

To run on a device, put `DEVELOPMENT_TEAM = <your team ID>` in `Local.xcconfig`.

## Overview

Planned design. `JazzCore` and the notation screen are built; the player is not; see [docs/ARCHITECTURE.md](docs/ARCHITECTURE.md).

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

## Tests

```sh
swift test --package-path JazzCore
```

## License

Copyright © 2026 George K. Thiruvathukal. The code is released under the [MIT License](LICENSE).
Bundled third-party assets are listed in [NOTICE.md](NOTICE.md).

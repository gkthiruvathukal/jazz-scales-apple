# Jazz Scales for iOS

A native iOS app for practicing jazz scales, written in Swift and SwiftUI. It is the iOS counterpart of
[Jazz Scales for Android](https://github.com/gkthiruvathukal/jazz-scales-android) and the
[web app](https://jazz-scales.gkt.sh/).

> **Status: early development.** The music logic is written and tested; there is no app to run yet. See [docs/PLAN.md](docs/PLAN.md) and
> [TODO.md](TODO.md).

## Overview

Planned design. Only `JazzCore` is built so far; see [docs/ARCHITECTURE.md](docs/ARCHITECTURE.md).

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

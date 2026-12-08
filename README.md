# Jazz Scales for iOS

[![Build](https://github.com/gkthiruvathukal/jazz-scales-apple/actions/workflows/build.yml/badge.svg)](https://github.com/gkthiruvathukal/jazz-scales-apple/actions/workflows/build.yml)

A native iOS app for practicing jazz scales, written in Swift and SwiftUI. It is the iOS counterpart of
[Jazz Scales for Android](https://github.com/gkthiruvathukal/jazz-scales-android) and the
[web app](https://jazz-scales.gkt.sh/).

> **Status: early development.** The Android app's features are in place. Checked mostly in the Simulator; not yet run on an iPhone. See [docs/PLAN.md](docs/PLAN.md) and
> [TODO.md](TODO.md).

| Two staff lines, light | One staff line, dark |
| --- | --- |
| <img src="docs/screenshots/main-light.png" width="300" alt="C major scale in steps on two staff lines"> | <img src="docs/screenshots/one-line-dark.png" width="300" alt="D-flat altered scale in sevenths on one staff line, dark theme"> |

<img src="docs/screenshots/playing.png" width="300" alt="Playback with the current note highlighted">

## What it does

- 26 scales in 14 keys, grouped by family, with the matching chord symbol.
- Notation on one or two staff lines, with Auto, Sharps or Flats.
- 17 instruments, all bundled, with an octave control from -3 to +3.
- Seven interval patterns and six swing feels, tempo 40 to 240 BPM.
- Splash, developer-preview terms (asked once), About, and System, Light or Dark theme.
- Settings are remembered.

| Splash | Terms | Another instrument | About |
| --- | --- | --- | --- |
| <img src="docs/screenshots/splash.png" width="200" alt="Splash"> | <img src="docs/screenshots/terms.png" width="200" alt="Developer preview terms"> | <img src="docs/screenshots/instrument.png" width="200" alt="Upright bass playing"> | <img src="docs/screenshots/about.png" width="200" alt="About"> |

## How it behaves

- Play, Pause/Resume and Stop. The note you hear is highlighted.
- Tempo, loop, feel, accent and octave can change while playing.
- Changing key, scale, interval pattern or instrument stops playback.
- Picking an instrument shows a progress bar while it is unpacked and sets a suitable octave.
- A call, unplugging headphones or leaving the app pauses it.

## Build

Needs Xcode and [XcodeGen](https://github.com/yonaskolb/XcodeGen) (`brew install xcodegen`).

```sh
xcodegen
open JazzScales.xcodeproj
```

To run on a device, put `DEVELOPMENT_TEAM = <your team ID>` in `Local.xcconfig`.

## Demo video

```sh
brew install ffmpeg
tools/make-demo-video.py           # about 2.5 minutes; --quick for a 30-second check
```

It records a scripted tour in the Simulator, with the app's own audio, and writes
`build/demo/jazz-scales-demo.mp4`. The **Demo video** workflow does the same on GitHub: run it from the
Actions tab and download the `demo-video` artifact.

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

[GitHub Actions](.github/workflows/build.yml) runs the tests and builds the app on every push and pull request.

## License

Copyright © 2026 George K. Thiruvathukal. The code is released under the [MIT License](LICENSE).
Bundled third-party assets are listed in [NOTICE.md](NOTICE.md).

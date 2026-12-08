# AGENTS.md — Jazz Scales (iOS)

Native iOS version of Jazz Scales, written in **Swift and SwiftUI**. A snapshot of the Android app in
`reference/android/` is the working reference; the web app in `../jazz-patterns/projects/web` is the
original.

## Resume here (state as of 2026-12-07)

**Built:** all of Android v0.1.1's features, checked mostly in the Simulator. The author liked the piano
there. Not yet run on a phone. The public repository is `gkthiruvathukal/jazz-scales-apple` (the local folder
is still `jazz-scales-ios`), with a build-and-test workflow. The
author wants a working app before any thought about donation links and App Review.
Debug builds accept `-autoplay` and `-about`. Launch arguments such as `-key Db` override saved settings,
so relaunch without them before handing the app to the author. Xcode 27 shows simulators in Device Hub.

`tools/make-demo-video.py` records a demo with sound, locally or via the Demo video workflow (quick tour
verified on GitHub 2026-12-08; the full tour has not run there). Local runs crashed with an audio `RPC
timeout` while the Mac was dropping into sleep; confirm they work again with it awake.

**When the author says "resume":**

1. Read [docs/PLAN.md](docs/PLAN.md) (decisions, order of work, open questions) and [TODO.md](TODO.md).
2. Check `git status`, `git log --oneline`, `xcrun simctl list runtimes` and `which xcodegen`; the
   environment notes below may be out of date.
3. Say briefly where things stand, and ask the plan's open questions that are still unanswered, in plain
   language. Record the answers in the plan.
4. Next piece of work: the author's testing, then running on their iPhone.

**Keep this section current** at the end of each working session, so the next one can pick up from it.

## Working agreements

These come from the Android project.

- Android and iOS are worked on in separate sessions. Don't change `../jazz-scales-android` from here.
- **No `Co-Authored-By` or any Claude attribution** in commits, PR bodies or files. Write plain commit
  messages.
- Make each fix its own clear commit. Once there is a remote, pushing requested work to `main` is fine.
  Ask before committing work that wasn't requested, and before creating the GitHub repository, tags,
  releases, issues or secrets, and before installing tools or large downloads.
- Say briefly what you are doing before longer steps, and bound every wait loop. Long silent commands
  read as being stuck. An interrupted command may have partly run: check `git status`.
- Verify UI work in the Simulator with screenshots, and say plainly what is verified and what isn't.
  Audio quality and timing can only be judged by ear on a phone.
- No settings screen. Controls go on the main screen (top bar or a tab) or are left out. Don't tuck
  controls into the About screen.
- Whenever something takes noticeable time (such as loading a sound), show that it is happening.
- **Keep the docs current:** README (with screenshots that show behavior), this file and TODO.
- **Keep the models current.** `docs/ARCHITECTURE.md` and a clear overview diagram in the README describe
  the code as it is. Any change to files, data flow, threading, playback states or core types updates
  them in the same commit. After editing a diagram, check on GitHub that it renders and reads clearly.
- The author signs in to Apple accounts themselves. Never handle Apple ID passwords, and never commit
  signing material.

## Environment (checked 2026-12-07)

- macOS 26.7.2, Apple Silicon. Xcode 27.2, Swift 6.4.2.
- iOS 27.2 Simulator runtime installed. No iOS 17 runtime, so iOS 17 behavior is untested.
- `xcodegen`, `node`, `ffmpeg` and `magick` are installed (Homebrew); `swiftformat` is not.

## Data and assets

- `JazzScales/Resources/scales.json` is exported by the Python model in jazz-patterns and copied from the
  web app unchanged. Never hand-edit it.
- `JazzScalesTests/Fixtures/sequence-fixtures.json` holds the 2,548 scale × key × pattern cases produced
  by the web app's real `sequence.ts`. Regenerate with `node tools/gen-sequence-fixtures.mjs` whenever
  the data or `sequence.ts` changes. The Swift port must match them note for note.
- `JazzScales/Resources/piano/<midi>.pcm` is the Splendid Grand Piano, raw 44.1 kHz mono 16-bit
  little-endian, the same files as Android.
- `JazzScales/Resources/instruments/<id>/<midi>.mp3` come from `tools/extract-gm-samples.mjs`.
- `design/logo.png` is the ii–V–I logo, for the app icon and splash (a placeholder on Android too).

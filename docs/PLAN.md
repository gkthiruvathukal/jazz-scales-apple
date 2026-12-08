# Plan: Jazz Scales for iOS

## Decisions (2026-12-07)

- Native **Swift and SwiftUI**, following Apple's design conventions.
- Its own folder and repository (`jazz-scales-ios`). No code is shared with Android; the two stay in
  step through the same `scales.json` and test cases.
- **No paid Apple account for now.** Build and test in the Simulator and, with a free Apple ID, on the
  author's own device (an install lasts about 7 days). Revisit when other people need the app: Apple
  Developer Program ($99 a year), or a fee waiver, which requires Loyola to enroll as the organization.
- Parity target: **Android v0.1.1**.

## Proposed, not yet confirmed

- Bundle identifier `org.gkt.jazzscales`, as on Android.
- Minimum iOS 17.
- A local Swift package (`JazzCore`) for the music logic, so its tests run with `swift test` on the Mac
  without a Simulator.
- Generate the Xcode project from a text file with XcodeGen (needs `brew install xcodegen`), so project
  changes can be reviewed.

## Open questions for the author

1. Is there an iPhone (or iPad) to test on, and which iOS version?
2. Are the proposals above acceptable?
3. For later distribution: enroll personally, or ask Loyola?

## Order of work

1. **Setup:** project, Swift package, `.github/workflows` (standard macOS runners are free for public
   repositories).
2. **Music logic:** data model and loader, `sequenceForChart`, swing timing, scale groups, with tests
   against the fixtures.
3. **Notation and screen:** SwiftUI `Canvas` with Bravura; controls; theme.
4. **Audio:** `AVAudioEngine` with a source node doing the mixing, sample loading, highlight timed to
   what is heard, pause/resume/loop, interruptions and backgrounding.
5. **Intro and About**, saved settings, docs and screenshots.
6. **Distribution:** only once an account is decided.

## Where to look in the Android reference

| For | See (`reference/android/`) |
| --- | --- |
| What the app does and how it behaves | `README.md` ("What it does today", "How it behaves"), `docs/screenshots/features.md` |
| Models and design decisions | `docs/ARCHITECTURE.md`, `docs/design-notes.md` |
| Interval patterns, chord symbols, swing feels | `app/src/main/java/org/gkt/jazzscales/Scales.kt`, `app/src/main/java/org/gkt/jazzscales/Swing.kt` and the tests |
| Mixer, note release, pause fade, highlight timing | `app/src/main/java/org/gkt/jazzscales/SamplePlayer.kt`, `app/src/main/java/org/gkt/jazzscales/NoteQueue.kt` |
| Instruments, default octaves, loudness, silent samples | `app/src/main/java/org/gkt/jazzscales/Instruments.kt`, `app/src/main/java/org/gkt/jazzscales/SampleBank.kt` |
| Notation geometry | `app/src/main/java/org/gkt/jazzscales/Staff.kt` |
| Controls, ranges, defaults, saved settings | `app/src/main/java/org/gkt/jazzscales/MainActivity.kt` |
| Scale families | `app/src/main/java/org/gkt/jazzscales/ScaleGroups.kt` |
| Splash, preview terms, About wording | `app/src/main/java/org/gkt/jazzscales/Intro.kt` |

## Things to get right

- **One playback state type** (loading, stopped, playing, paused). Android keeps this state twice.
- **Handle interruptions and backgrounding** from the start (`AVAudioSession`). Android does neither.
- **The render callback is real-time:** no allocation, locks or file access in it.
- **Instrument format:** iOS appears not to read Ogg Vorbis natively (confirm this). Plan to use the MP3
  versions of the same FluidR3_GM soundfont from `gleitz/midi-js-soundfonts`, using
  `tools/extract-gm-samples.mjs` (adapted for MP3, not yet run). Trim the encoder's leading silence, and skip the recordings that are
  digital silence. Fetching them is a download: ask first.
- **Support links:** App Review restricts donations and tips. The GitHub Sponsors and Loyola links and QR
  codes could cause rejection. Check the current
  [guidelines](https://developer.apple.com/app-store/review/guidelines) before building that part.
- **Piano naming:** call the bundled set "Grand Piano (Splendid)"; the web app labels it "Salamander".

## What the author cares about

Learned while building the Android app. Treat these as requirements.

- **Parity with the web app**, including: both grand pianos, scales grouped by family, all six swing
  feels, and tempo up to 240.
- **Appearance choice on the main screen**, not inside About.
- **Show that loading is happening** (progress bar, and Play reads "Loading…"). The author noticed a delay
  on non-piano instruments on a Pixel 8. Caching decoded audio was considered and left out for now.
- **Docs that show behavior:** a feature list, a "How it behaves" section, screenshots of each feature
  and a clear overview diagram in the README.

## Known from Android, not yet settled

- Note release times per instrument still need tuning by ear.
- Sound quality at the octave extremes (±3) is unchecked; high notes beyond the recordings are pitched up.

## Sources checked on 2026-12-07

Recheck before relying on them.

- macOS runners for public repositories: <https://docs.github.com/en/actions/reference/runners/github-hosted-runners>
- Fee waiver: <https://developer.apple.com/support/fee-waiver>
- TestFlight external testers: <https://developer.apple.com/help/app-store-connect/test-a-beta-version/invite-external-testers>

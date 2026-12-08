# TODO

Order and reasoning are in [docs/PLAN.md](docs/PLAN.md). Parity target: Android v0.1.1.

## Setup
- [x] Answer the open questions in the plan
- [x] Install an iOS Simulator runtime
- [x] `JazzCore` Swift package
- [x] Xcode project
- [ ] Create the GitHub repository (with the author's OK) and CI

## Music logic
- [x] Load `scales.json`
- [x] Interval patterns (Steps … Sevenths), passing all 2,548 fixture cases
- [x] Swing: six feels, off-beat accent (0–60, default 20), down-beat level (30–120, default 100)
- [x] Scale families, chord symbol display, accidentals (Auto / Sharps / Flats)

## Screen
- [x] Key, scale (grouped) and interval pattern controls
- [x] Notation: one or two staff lines (default two), step/degree labels
- [x] Tempo 40–240 (default 96), Loop (default on), Play / Pause / Resume, Stop
- [x] Sound (instrument, octave −3 to +3), Feel and Notation controls
- [x] Theme: System / Light / Dark
- [x] Saved settings

## Audio
- [x] Mixer and sequencer on `AVAudioEngine`; note release; pause fade
- [x] Highlight timed to the audio output
- [x] Grand Piano (Splendid)
- [x] The other 16 instruments, including Acoustic Grand Piano
- [x] Loading progress, with Play unavailable until ready
- [x] Interruptions and backgrounding

- [ ] Judge sound, timing and highlight by ear on the iPhone; test interruptions there

## App
- [x] Splash and developer-preview terms
- [x] About (see the plan about support links)
- [x] App icon from the ii–V–I logo (`design/logo.png` is 512×512; iOS needs 1024×1024)
- [x] README with screenshots and overview diagram; models in `docs/ARCHITECTURE.md`
- [ ] Accessibility (VoiceOver, Dynamic Type); iPad and landscape

## Later
- [ ] Before the App Store: review the support links, the preview wording and a final app icon
- [ ] Apple Developer Program or fee waiver, then TestFlight

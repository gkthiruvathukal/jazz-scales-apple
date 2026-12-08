# TODO

Order and reasoning are in [docs/PLAN.md](docs/PLAN.md). Parity target: Android v0.1.1.

## Setup
- [ ] Answer the open questions in the plan
- [ ] Install an iOS Simulator runtime
- [x] `JazzCore` Swift package
- [ ] Xcode project
- [ ] Create the GitHub repository (with the author's OK) and CI

## Music logic
- [x] Load `scales.json`
- [x] Interval patterns (Steps … Sevenths), passing all 2,548 fixture cases
- [x] Swing: six feels, off-beat accent (0–60, default 20), down-beat level (30–120, default 100)
- [x] Scale families, chord symbol display, accidentals (Auto / Sharps / Flats)

## Screen
- [ ] Key, scale (grouped) and interval pattern controls
- [ ] Notation: one or two staff lines (default two), step/degree labels
- [ ] Tempo 40–240 (default 96), Loop (default on), Play / Pause / Resume, Stop
- [ ] Sound (instrument, octave −3 to +3), Feel and Notation controls
- [ ] Theme: System / Light / Dark
- [ ] Saved settings

## Audio
- [ ] Mixer and sequencer on `AVAudioEngine`; note release; pause fade
- [ ] Highlight timed to the audio output
- [ ] Grand Piano (Splendid)
- [ ] The other 16 instruments, including Acoustic Grand Piano
- [ ] Loading progress, with Play unavailable until ready
- [ ] Interruptions and backgrounding

## App
- [ ] Splash and developer-preview terms
- [ ] About (see the plan about support links)
- [ ] App icon from the ii–V–I logo (`design/logo.png` is 512×512; iOS needs 1024×1024)
- [ ] README with screenshots and overview diagram; models in `docs/ARCHITECTURE.md`
- [ ] Accessibility (VoiceOver, Dynamic Type); iPad and landscape

## Later
- [ ] Apple Developer Program or fee waiver, then TestFlight

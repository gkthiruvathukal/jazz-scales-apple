# Android screen layout and design decisions

Copied from the Android project's agent notes. Reference only.

## Screen layout

One screen that fits a phone without scrolling. The chord symbol is the top-bar title. Always visible:
Key and Scale, an Intervals slider (Steps to Sevenths), the staff, and Tempo with the Loop switch;
Play/Pause/Resume and Stop float bottom-right. Controls with sensible defaults live in three tabs, not
a settings screen: **Sound** (instrument picker with a loading progress bar, octave), **Feel** (swing preset, off-beat
accent, down-beat level) and **Notation** (Accidentals, Staff lines). Octave is playback-only
(`SamplePlayer.transpose`); the printed notes never change.
The top bar also has **Theme** (System / Light / Dark, saved as `theme` in SharedPreferences
`settings`; system bar icons follow it) and **About** (version, description, copyright, credits,
links, support QR codes). The Scale and Instrument menus have group headings (`GroupedDropdown`).
While an instrument loads, Play reads "Loading…" and ignores taps.
Each slider is a `SliderRow` with its label and value on the left so it takes one row. Keep new
controls out of a settings menu (see Working agreements).

## Key design decisions

- **Data**: `scales.json` is the single source of truth, exported by the Python/Abjad model. Re-copy it
  when the web app's data changes; don't hand-edit. Notes carry spelling (`name`/`accidental`) plus
  `flat_*`/`sharp_*` alternates (not yet used here).
- **Sequence logic** (`sequenceForChart`) must stay behaviorally identical to `sequence.ts`: every
  pattern is a 16-eighth, two-measure phrase that loops cleanly. `SequenceParityTest` enforces this for
  all 2,548 scale × key × pattern combinations against `app/src/test/resources/sequence-fixtures.json`,
  which `node tools/gen-sequence-fixtures.mjs` generates from the web app's real `sequence.ts` (Node 22.18+;
  pass the web app path if it is not at `../jazz-patterns/projects/web`). When `scales.json` or
  `sequence.ts` changes, re-copy the data, regenerate, run `./gradlew testDebugUnitTest`, and commit the
  fixture. The test also fails if the fixture is older than the app's `scales.json`.
- **Accidentals**: every sharp/flat is written on its note and there is no key signature, matching the web app and print book. The Auto/Sharps/Flats preference swaps the displayed spelling only (`Note.spelled`); the data's alternates exist only for the ten black keys, so the octave never changes and playback uses `midi`.
- **Notation** (`Staff.kt`): no library. Draws lines/beams with Canvas and glyphs (clef, noteheads,
  accidentals, time sig) from Bravura via SMuFL code points. All geometry is in staff-space units, so it
  scales with width. Eighths are deliberately unbeamed: each note has its own stem and SMuFL flag, stem up below the middle line (B4 = step 34) and down on or above it, 3.5 spaces long (extended to reach the middle line). The canvas is cropped to the drawn extent (`staffExtent`), so keep it in sync with the drawing code. A setting picks 1 or 2 staff lines (default 2: one measure per line, 34 staff spaces wide so the notation is larger and accidentals have room; 1 line is two measures in 44 spaces and gets crowded with many accidentals). The clef repeats on each line; the time signature appears only on the first.
  Staff step numbering: C4 = 28, bottom line E4 = 30.
- **Swing** (`Swing.kt`, plain Kotlin, unit-tested): eighths play in beat pairs, down-beat first. The off-beat lands at `ratio/(ratio+1)` of the beat; the accent adds velocity to the off-beat and the down-beat level sets the other, both only when swung (as in `player.ts`). Velocity scales the single piano layer's gain. Settings are read per note, so they change live. Run `./gradlew testDebugUnitTest`.
- **Instruments**: 17 sounds in four groups, mirroring the web app (`Instruments.kt`). The default is the
  bundled Splendid Grand Piano (raw PCM; the web app labels the same set "Salamander"). The other 16,
  including the Acoustic Grand Piano, are FluidR3_GM samples (CC BY 3.0, credited in `NOTICE.md`)
  extracted by `tools/extract-gm-samples.mjs` as 25 unmodified Ogg Vorbis files each (every third semitone,
  A1 to A7, 8.1 MB in all). Picking an instrument applies its default octave (basses -2, trombone and tenor
  sax -1). Notes end at their duration with a short release so horns and basses stay articulate; both grand
  pianos ring out. Each instrument's loudness is matched to the Splendid piano's RMS (the FluidR3 samples
  are about 5-9x quieter) with a peak ceiling so boosting never clips. Some high recordings are digital
  silence and are skipped (`isSilent`). Ogg files are decoded on first use (`SamplePlayer.prepare`, with
  progress), and only the two most recent instruments stay in memory. If you change the instrument list,
  update the script, the list, and `InstrumentsTest`.
- **Preview gate** (`Intro.kt`): `IntroGate` shows a ~2.2 s splash (`SPLASH_MILLIS`, tap to skip), then
  the acknowledgment screen until the user ticks the box and continues; acceptance is stored in
  SharedPreferences `legal` (`accepted_terms` >= `TERMS_VERSION`; bump the constant to re-prompt
  everyone if the wording changes materially). Quit finishes the activity. An app can't gate its own
  install, so this gate is on first launch. The copyright line is `COPYRIGHT` ("© 2026 George K.
  Thiruvathukal"); keep it on the splash, the terms screen and About.
- **Audio** (`SamplePlayer.kt`): Splendid Grand Piano (same source as the web app's smplr
  `SplendidGrandPiano`), mezzo-piano layer, trimmed to 4 s with a 1 s fade. Other pitches are made by
  linear-interpolated resampling of the nearest sample. Note timing comes from the audio sample clock
  (render thread, 512-frame blocks), not timers, so tempo stays steady. `onNote` fires when each note reaches the
  output (`NoteQueue` against the `AudioTrack` timestamp), which drives the highlight.
- Samples were fetched from
  `https://smpldsnds.github.io/sfzinstruments-splendid-grand-piano/samples/Mp <Note>.ogg` and converted
  with ffmpeg (`-t 4 -af afade=t=out:st=3:d=1 -ac 1 -ar 44100 -f s16le`). Sharp-named files
  (e.g. `Mp G#2`) returned errors, so those pitches are resampled from neighbours.

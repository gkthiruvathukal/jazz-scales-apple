#!/usr/bin/env node
// Extracts a sparse set of General MIDI instrument samples from the pre-rendered FluidR3_GM soundfonts
// of https://github.com/gleitz/midi-js-soundfonts (Creative Commons Attribution 3.0; add the credit to
// NOTICE.md) into JazzScales/Resources/instruments/<instrument>/<midi>.mp3.
//
//   node tools/extract-gm-samples.mjs
//
// UNTESTED: adapted from the Android script, which takes the Ogg versions. Downloads from the network,
// so ask the author first. MP3 adds leading silence that the app should trim.
import { mkdirSync, rmSync, writeFileSync } from "node:fs";
import { dirname, resolve } from "node:path";
import { fileURLToPath } from "node:url";

// Everything except the bundled Splendid piano; keep in sync with the app's instrument list.
const INSTRUMENTS = [
  "acoustic_grand_piano", "electric_piano_1", "vibraphone", "marimba",
  "acoustic_guitar_nylon", "electric_guitar_jazz",
  "acoustic_bass", "electric_bass_finger", "fretless_bass",
  "trumpet", "muted_trumpet", "trombone", "alto_sax", "tenor_sax", "flute", "clarinet",
];
const FIRST = 33, LAST = 105, STEP = 3; // A1 .. A7, every minor third
const NAMES = ["C", "Db", "D", "Eb", "E", "F", "Gb", "G", "Ab", "A", "Bb", "B"]; // gleitz spells black keys with flats
const noteName = (midi) => `${NAMES[midi % 12]}${Math.floor(midi / 12) - 1}`;

const root = resolve(dirname(fileURLToPath(import.meta.url)), "..");
let total = 0;
for (const name of INSTRUMENTS) {
  const url = `https://gleitz.github.io/midi-js-soundfonts/FluidR3_GM/${name}-mp3.js`;
  const res = await fetch(url);
  if (!res.ok) throw new Error(`${url}: HTTP ${res.status}`);
  const text = await res.text();
  const samples = new Map([...text.matchAll(/"([A-G][b#]?-?\d)":\s*"data:audio\/(?:mp3|mpeg);base64,([^"]+)"/g)].map((m) => [m[1], m[2]]));
  const dir = resolve(root, "JazzScales/Resources/instruments", name);
  rmSync(dir, { recursive: true, force: true });
  mkdirSync(dir, { recursive: true });
  let bytes = 0, count = 0;
  for (let midi = FIRST; midi <= LAST; midi += STEP) {
    const b64 = samples.get(noteName(midi));
    if (!b64) throw new Error(`${name}: no sample for ${noteName(midi)}`);
    const buf = Buffer.from(b64, "base64");
    writeFileSync(resolve(dir, `${midi}.mp3`), buf);
    bytes += buf.length;
    count++;
  }
  total += bytes;
  console.log(`${name.padEnd(24)} ${count} samples  ${(bytes / 1024).toFixed(0)} KB`);
}
console.log(`total ${(total / 1048576).toFixed(1)} MB`);

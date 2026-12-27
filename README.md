# music-theory

Spelled pitches, intervals, keys and scales, meter and rational time, transposition and respelling, a chord-symbol grammar with dialects, Roman numerals, key detection, and key fit with a tuning offset. Common Lisp, with one dependency: [value-protocol](https://github.com/egao1980/value-protocol).

**Status:** MT0–MT5 and the 0.5.1 and 0.5.2 amendments are implemented. MT5 (0.6.0): key fit with a tuning offset ([#22](https://github.com/egao1980/music-theory/issues/22)), team-solve: 1449 tests, 3149 assertions. The rules are in the file headers, and the Rove suite (MT5: `tests/mt5-test.lisp`) is the specification. The design and its locked decisions are in the capability brief [cl-stack/docs/capabilities/music-theory.md](https://github.com/egao1980/cl-stack/blob/main/docs/capabilities/music-theory.md).

**0.7.5:** on ABCL, 𝄪 and 𝄫 in a string parse and print correctly; before, a double sharp could read as a double flat ([#46](https://github.com/egao1980/music-theory/issues/46)). ABCL's own UTF-8 file and console streams still garble characters outside the BMP: such text is refused with `invalid-pitch` or its chord and Roman numeral counterparts. Use `##` / `x` and `bb` there.

**0.7.4:** constructors refuse a value outside its slot's type on every Lisp, ABCL and Miser included; before, only where `defstruct` does ([#43](https://github.com/egao1980/music-theory/issues/43)).

**0.7.3:** `spell-sequence` keeps E♭ in A minor A E E♭ D: a rise of a fifth into the note before turns the line back, like a whole step (BWV 434; [#41](https://github.com/egao1980/music-theory/issues/41)).

**0.7.2:** `spell-sequence` in minor keys writes a chromatic step down from the 4th or 5th degree as its leading tone (C minor G F♯ F), and the raised seventh reached by an augmented interval and falling a semitone as the lowered tonic (Tristan's A♭ in A minor). The chromatic-lines corpus is now 501/501 with the key ([#18](https://github.com/egao1980/music-theory/issues/18)).

**0.7.1:** value-protocol 0.2.5: faster reads from pitch and interval vectors (`bench/RESULTS.md`).

**0.7.0:** `spelled-pitch`, `pitch-class-name` and `interval` are value-protocol records, and their numbers are bounded.

- Everything that worked before still does: `make-spelled-pitch`, `make-interval`, the readers, `equalp`, `#S(…)`.
- New: `spelled-pitch=`, `spelled-pitch-hash`, `spelled-pitch-with`, and flat vectors (`make-spelled-pitch-vector`, `spelled-pitch-vref`, `spelled-pitch-vset`), three bytes a pitch. The same for `pitch-class-name` and `interval` (four bytes an interval).
- Changed: an octave is one byte, -128..127 (type `octave`). It was any integer in 0.5.1 to 0.6.0. Hearing spans about octaves 0 to 10, and the byte leaves room for values the library builds at the edges (`B#-2`, `G10`). Outside the range the constructor signals `type-error`, and `parse-pitch`, `transpose-pitch` and `pitch-of-degree` signal `invalid-pitch`.
- Changed: an interval's steps and semitones are -32767..32767 (type `interval-size`). They were any integer. The widest interval between two pitches is 1791 steps and 3075 semitones, so there is room for a finer unit later. Outside the range `make-interval` signals `type-error` and `parse-interval` signals `invalid-interval`.

```sh
cl-repo test --system music-theory
```

| File | Contents |
|------|----------|
| `src/pitch.lisp`, `src/fifths.lisp`, `src/interval.lisp` | spelled pitches, the line of fifths, intervals (MT0) |
| `src/meter.lisp`, `src/time.lisp`, `src/tempo.lisp` | meter and metric weight, durations and tie splitting, tempo and phrase windows (MT1) |
| `src/key.lisp`, `src/chord.lisp`, `src/roman.lisp` | keys, scales and degrees, the chord-symbol value, Roman numerals (MT2) |
| `src/chord-symbol.lisp`, `src/chord-tones.lisp` | the chord-symbol grammar, dialects and printer; realisation, essential tones, transposition; MusicXML `<kind>` (MT3, 0.5.1) |
| `src/spell.lisp`, `src/transpose.lisp` | spelling with the deciding rule, transposition between keys, enharmonic keys (MT4, 0.5.1, 0.5.2) |
| `src/key-detect.lisp` | `pitch-class-histogram`, `detect-key` (MT4); real pitches with cents in `pitch-class-histogram`, split between the two nearest classes (MT5) |
| `src/key-fit.lisp` | `key-fit`, `make-key-fit` and `+key-fit-offsets+`, `fit-key`, the joint search over the 24 keys and the offsets -50 … 49 cents (MT5) |
| `src/conditions.lisp` | the conditions of every slice; `no-key-evidence` (given, MT5) |

## License

MIT, see [LICENSE](LICENSE).

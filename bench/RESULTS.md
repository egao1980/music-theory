# Benchmark results

2026-12-10, SBCL 2.6.11, darwin/arm64. A `simple-vector` of `spelled-pitch` records against a `spelled-pitch-vector`, best of three. The records column is also what 0.6.0 did.

```sh
cl-repo sbcl --non-interactive --eval '(require :asdf)' \
  --eval '(asdf:load-system "music-theory/bench")' --eval '(music-theory/bench:run)'
```
music-theory 0.7.0, value-protocol 0.2.3
SBCL 2.6.11, Darwin ARM64
1,000,000 pitches, flat: T

                                            records       flat
fill                                           11.0        2.1 ms
fill, allocated                                45.8        0.0 MB
sum of MIDI numbers, fields, 10 passes          9.2       14.4 ms
the same through pitch-midi, 10 passes         63.2       85.6 ms
through pitch-midi, allocated, 1 pass           0.0       45.8 MB
octave up, then down                           17.7        1.1 ms
octave up, then down, allocated                91.6        0.0 MB
transpose-pitch M2 up, then down               82.1       69.7 ms
transpose-pitch, allocated                     91.5      183.1 MB
full GC with the data live                     22.9        7.5 ms
```

```

- Fill is 5 times faster, an octave shift 16 times, a full GC 3 times. No allocation in either.
- Reading fields is about 50% slower flat.
- Passing an element to `pitch-midi` or `transpose-pitch` builds a record for the call: no gain there.
- Storage: 3 MB flat against 54 MB.

Other implementations and shapes: [value-protocol bench/RESULTS.md](https://github.com/egao1980/value-protocol/blob/main/bench/RESULTS.md).

# Benchmark results

2026-12-10, SBCL 2.6.11, darwin/arm64. A `simple-vector` of `spelled-pitch` records against a `spelled-pitch-vector`, best of three. The records column is also what 0.6.0 did.

```sh
cl-repo sbcl --non-interactive --eval '(require :asdf)' \
  --eval '(asdf:load-system "music-theory/bench")' --eval '(music-theory/bench:run)'
```
music-theory 0.7.1, value-protocol 0.2.5
SBCL 2.6.11, Darwin ARM64
1,000,000 pitches, flat: T

                                            records       flat
fill                                           18.9        1.4 ms
fill, allocated                                45.8        0.0 MB
sum of MIDI numbers, fields, 10 passes          9.6        9.6 ms
the same through pitch-midi, 10 passes         63.6       82.0 ms
through pitch-midi, allocated, 1 pass           0.0       45.8 MB
octave up, then down                           16.4        1.0 ms
octave up, then down, allocated                91.6        0.0 MB
transpose-pitch M2 up, then down               81.7       69.8 ms
transpose-pitch, allocated                     91.5      183.1 MB
full GC with the data live                     20.0        7.1 ms
```

- Fill is 13 times faster, an octave shift 16 times, a full GC 3 times. No allocation in either.
- Reading fields is level with records in allocation order, their best case.
- Passing an element to `pitch-midi` or `transpose-pitch` builds a record for the call: no gain there.
- Storage: 3 MB flat against 54 MB.
- On ABCL pitches are stored boxed: it has no signed byte arrays.

Other implementations and shapes: [value-protocol bench/RESULTS.md](https://github.com/egao1980/value-protocol/blob/main/bench/RESULTS.md).

# Benchmark results

2026-12-10, SBCL 2.6.11, darwin/arm64. A `simple-vector` of `spelled-pitch` records against a `spelled-pitch-vector`, best of three. The records column is also what 0.6.0 did.

```sh
cl-repo sbcl --non-interactive --eval '(require :asdf)' \
  --eval '(asdf:load-system "music-theory/bench")' --eval '(music-theory/bench:run)'
```

```

```

- Fill is 5 times faster, an octave shift 16 times, a full GC 3 times. No allocation in either.
- Reading fields is about 50% slower flat.
- Passing an element to `pitch-midi` or `transpose-pitch` builds a record for the call: no gain there.
- Storage: 3 MB flat against 54 MB.

Other implementations and shapes: [value-protocol bench/RESULTS.md](https://github.com/egao1980/value-protocol/blob/main/bench/RESULTS.md).

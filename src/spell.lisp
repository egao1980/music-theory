;;;; MT4 spelling: MIDI numbers to spelled pitches, by distance on the line of fifths.
;;;;
;;;; SPELL-MIDI midi &key key previous → (values spelled-pitch ambiguity rule)
;;;; SPELL-SEQUENCE midis &key key (window 8) → (values pitches ambiguities rules)
;;;;   MIDI is an (INTEGER 0 127) and MIDIS a proper list of them; KEY a KEY or
;;;;   NIL; PREVIOUS a SPELLED-PITCH or NIL; WINDOW a non-negative integer.
;;;;   Anything else is a TYPE-ERROR. SPELL-SEQUENCE returns three fresh lists
;;;;   as long as MIDIS (NIL, NIL and NIL for no notes): the SPELLED-PITCHes,
;;;;   for each note its ambiguity, a rational from 0 to 1, and for each note
;;;;   the deciding rule, a keyword :S0 .. :S7 (below). SPELL-MIDI returns the
;;;;   same three for its one note.
;;;;
;;;; Own rules, not an import: music-spelling (Apache-2.0) was evaluated for an
;;;; unmodified import and rejected. Its penalties can carry a key only as the
;;;; starting accidental table of its first block of notes, a single note
;;;; ignores penalties and table alike (61 in Db major is C#), it returns no
;;;; per-note score, it keeps global state, and it fails on a sequence whose
;;;; length leaves one note in the last block. tests/fixtures/PROVENANCE.md has
;;;; the figures. Its ideas survive as rules S3 (parsimony), S4 (direction) and
;;;; S5 (augmented and diminished intervals).
;;;;
;;;; Candidates. The spellings of MIDI number m are the SPELLED-PITCHes with
;;;; PITCH-MIDI m and at most two accidentals. On the line of fifths they are the
;;;; positions f with 7f ≡ m (mod 12) in -15..19: two or three, 12 apart (60:
;;;; Dbb -12, C 0, B# 12; 68: Ab -4, G# 8). Position f and m give the pitch:
;;;; FIFTHS-PITCH-CLASS f names the letter and alter, and the octave is the one
;;;; whose PITCH-MIDI is m (B#3 and Cb5 for 60 and 71).
;;;;
;;;; The key. Its positions K are the scale's, with the raised seventh in minor:
;;;;   major  T + {-1 0 1 2 3 4 5}      (C major: F C G D A E B)
;;;;   minor  T + {-4 -3 -1 0 1 2 5}    (A minor: F C D A E B G#)
;;;; where T is (PITCH-FIFTHS (KEY-TONIC key)); for the 30 keys these are the
;;;; PITCH-FIFTHS of (SCALE-DEGREES key) and (SCALE-DEGREES key :variant
;;;; :harmonic). K sets the center (below). The key's notes N, which rule S1
;;;; keeps, are K and, in minor, the natural seventh and the raised sixth, T-2
;;;; and T+3 (+KEY-NOTE-POSITIONS+):
;;;;   major  N = K
;;;;   minor  T + {-4 -3 -2 -1 0 1 2 3 5}  (A minor: F C G D A E B F# G#)
;;;; the natural, harmonic and melodic forms together: for the 30 keys, the
;;;; PITCH-FIFTHS of SCALE-DEGREES under the three variants. Without a KEY,
;;;; SPELL-SEQUENCE takes the first key of
;;;;   (detect-key (pitch-class-histogram midis :weight :count))
;;;; or C major when that is NIL (no notes, or every pitch class equally often:
;;;; the chromatic scale). SPELL-MIDI without a KEY uses C major.
;;;;
;;;; The center of note i, c(i), is the mean of K together with the positions of
;;;; the WINDOW notes before note i (fewer at the start), as spelled; for
;;;; SPELL-MIDI, of K together with PREVIOUS's position, when given. It is an
;;;; exact rational; C major alone has the center 2 (D, the middle of F..B).
;;;;
;;;; Runs. Consecutive notes with the same MIDI number form a run, spelled once,
;;;; at its first note, i; every note of the run takes that spelling. The note
;;;; before the run is note i-1 and the note after it the first note past the
;;;; run. Rule by rule, the first that applies decides:
;;;;   S0  (SPELL-MIDI only) PREVIOUS has MIDI number m: PREVIOUS's spelling.
;;;;       (In SPELL-SEQUENCE it names the run: see the deciding rule, below.)
;;;;   S1  Key: a candidate in N. At most one is, since N spans fewer than 12
;;;;       positions. Every note of the key keeps the key's spelling: B#3 in C#
;;;;       major, Cb5 in Gb major, D4 in Eb minor, C##4 in D# minor; in minor
;;;;       the melodic and natural forms too: E4 and F4 in G minor, C4 and B3
;;;;       in D minor, B#3 and C#4 in D# minor. So a chromatic line through the
;;;;       6th and 7th degrees keeps them: G minor 55 54 53 52 51 50 is G3 F#3
;;;;       F3 E3 Eb3 D3 (the ground of Purcell's "When I am laid in earth"),
;;;;       E minor 59 60 61 62 63 64 is B3 C4 C#4 D4 D#4 E4.
;;;;   Otherwise LO is the largest candidate at or below c(i) and HI the
;;;;   smallest above it: the flatter and the sharper spelling nearest the
;;;;   center (Eb and D# in C major, D and C## in G# minor).
;;;;   S2  One side: when only LO or only HI exists, that one.
;;;;   S3  Consistency: the latest of the WINDOW notes before note i with m's
;;;;       pitch class, when its spelling is LO or HI: that spelling, so a
;;;;       chromatic note keeps its accidental (in B minor, F# E# C# E# E: the
;;;;       second E# keeps the first one's spelling). SPELL-MIDI: PREVIOUS,
;;;;       when it has m's pitch class and its spelling is LO or HI.
;;;;   S4  Resolution (SPELL-SEQUENCE only): the note after the run is one
;;;;       semitone above m: HI; one below: LO. The step is then diatonic:
;;;;       C major D D# E, E Eb D, G Ab G, A G# A; C## resolving to D# in B
;;;;       major, Ebb to Db in Ab major. Two cases come first, in minor keys
;;;;       only, where the composer writes the other step as the diatonic one:
;;;;       (a) Leading tone. The note before the run is one semitone above m
;;;;       and on the 4th or 5th degree (T-1 or T+1,
;;;;       +LEADING-TONE-DEGREE-POSITIONS+), the note after one below m, and
;;;;       the line does not turn back: it turns back when APPROACH, the
;;;;       latest note before the run before, lies a whole step or a perfect
;;;;       fifth below that note (+TURN-BACK-RISES+). Then: that degree's
;;;;       leading tone, its position + 5. C minor G F# F and F E Eb (Bach's
;;;;       royal theme), A minor D C# C and E minor A G# G. A minor D E Eb D
;;;;       and A E Eb D (BWV 434) turn back and keep Eb; other rises (the
;;;;       royal theme's B G F#, a sixth; E minor A2 A3 G#3, an octave) and
;;;;       falls (A minor A E D# D) keep the leading tone. C minor D Db C (the
;;;;       2nd degree) and every major key keep LO.
;;;;       (b) Lowered seventh, checked before S1. The candidate in N is the
;;;;       raised seventh (T+5, +LOWERED-NOTE-POSITIONS+), more than 5
;;;;       positions from the note before the run (an augmented or diminished
;;;;       interval, the augmented unison too), and the note after is one
;;;;       semitone below m: the candidate within 5 positions of the note
;;;;       before. A minor 60 68 67 is C4 Ab4 G4 (the Tristan Prelude), 67 68
;;;;       67 is G4 Ab4 G4; 69 68 67 keeps G#4.
;;;;   S5  Interval: when the note's ambiguity (below) is at least 3/4
;;;;       (+INTERVAL-RULE-AMBIGUITY+) and exactly one of LO and HI lies within
;;;;       5 positions of the note before the run (SPELL-MIDI: PREVIOUS), a
;;;;       third, fourth or other interval that is neither augmented nor
;;;;       diminished, that one: C major E G# B, F Ab C; after Eb4 in C major,
;;;;       66 is Gb4 (ambiguity 37/48). Below 3/4 the center prefers one of LO
;;;;       and HI by more than 3 positions, and S6 decides: D major 62 61 60 is
;;;;       D4 C#4 C4 and F major 69 70 71 is A4 Bb4 B4 (ambiguity 37/54 on the
;;;;       last note; S5 would take B#3 and Cb5, a semitone from the note before
;;;;       but five fifths outside the key).
;;;;   S6  Center: the one of LO and HI nearer c(i).
;;;;   S7  Tie: HI, after signalling AMBIGUOUS-SPELLING (below).
;;;; 0.5.1 (music-theory#14) amended S1 (N, not K) and S5 (the ambiguity
;;;; bound). Every 0.5.0 example above still holds; tests/mt51-test.lisp has
;;;; the regression rows and a corpus of chromatic lines from public-domain
;;;; works (tests/fixtures/PROVENANCE.md). 0.7.2 (music-theory#18) added S4
;;;; (a) and (b), minor keys only; every earlier example still holds, and the
;;;; corpus is spelled as notated with the key. 0.7.3 (music-theory#41)
;;;; added the rise of a fifth to the turn back of S4 (a).
;;;;
;;;; The deciding rule (0.5.2, music-theory#19). The third value names, for
;;;; each note, the rule above that decided it: the keyword :S0 .. :S7 of its
;;;; label. In SPELL-SEQUENCE every note of a run after its first is :S0 (it
;;;; takes the spelling of the note just before it), and no other note is. A
;;;; note that S7 decides is :S7 whatever a handler of AMBIGUOUS-SPELLING did
;;;; (USE-VALUE, MUFFLE-WARNING or declining). SPELL-MIDI's rule is never :S4.
;;;; The rule changes no spelling and no ambiguity: the first two values are
;;;; those of 0.5.1. Examples, the rules in note order:
;;;;   D major 62 66 67 68 69  D4 F#4 G4 G#4 A4   :S1 :S1 :S1 :S4 :S1
;;;;   C major 68 68 69        G#4 G#4 A4         :S4 :S0 :S1
;;;;   C major 64 68 71        E4 G#4 B4          :S1 :S5 :S1
;;;;   C major 60 66 60 66 60  C4 F#4 C4 F#4 C4   :S1 :S6 :S1 :S3 :S1
;;;;   C major 68              G#4                :S7
;;;; S2 needs the center at or above a note's sharpest candidate, or below its
;;;; flattest. With one of the 30 keys of the signatures and no window, that
;;;; candidate is in N and S1 decides first, so an S2 row needs remote
;;;; spellings in the window or another key: 68 in A# major (MAKE-KEY, center
;;;; 12; 68's candidates are -4 and 8 only) is G#4 by :S2, ambiguity 2/3.
;;;; S0-S7 stay a first-match list here (music-theory#13 moves them to the
;;;; logic family; these keywords are the explanation such a move would
;;;; surface).
;;;;
;;;; Ambiguity. For note i with MIDI number m, d is the distance from c(i) to
;;;; the nearest integer f with 7f ≡ m (mod 12), so 0 ≤ d ≤ 6, and the
;;;; ambiguity is d/6: 0 at the center, 1 midway between two spellings. Each
;;;; note of a run has its own center. SPELL-MIDI: d from its center. In C
;;;; major with no window, C 1/3, D 0, F 1/2, F# 2/3, C# 5/6, G# 1.
;;;;
;;;; AMBIGUOUS-SPELLING is signalled with SIGNAL, not WARN, so it is silent
;;;; unless handled: MIDI is m, CANDIDATES the list (LO HI) as SPELLED-PITCHes
;;;; of m. Two restarts surround it: USE-VALUE, whose value (a SPELLED-PITCH
;;;; whose PITCH-MIDI is m, else TYPE-ERROR) becomes the run's spelling, and
;;;; MUFFLE-WARNING, which keeps HI. A handler that declines also leaves HI. The
;;;; spelling chosen enters the window like any other.
;;;;
;;;; Properties: transposing MIDIS by octaves moves every spelling by the same
;;;; octaves; with a KEY, every note of the key's notes N is spelled from them
;;;; (in minor: from the natural, harmonic and melodic scales), except the
;;;; raised seventh that S4 (b) lowers.

(in-package #:music-theory)

(defparameter +key-positions+
  '((:major -1 0 1 2 3 4 5)
    (:minor -4 -3 -1 0 1 2 5))
  "Per mode, K: the line-of-fifths positions of the key's scale relative to the
tonic, the major scale and the harmonic minor scale (raised seventh). Their mean
sets the center. Data.")

(defparameter +key-note-positions+
  '((:major -1 0 1 2 3 4 5)
    (:minor -4 -3 -2 -1 0 1 2 3 5))
  "Per mode, N: the line-of-fifths positions relative to the tonic that rule S1
keeps, the major scale; in minor the natural, harmonic and melodic scales
together (+KEY-POSITIONS+ with the natural seventh -2 and the raised sixth 3).
Data (0.5.1, music-theory#14).")

(defparameter +leading-tone-degree-positions+
  '((:major) (:minor -1 1))
  "Per mode, the line-of-fifths positions relative to the tonic of the degrees whose
leading tone S4 writes for a chromatic step down from them: none in major, the 4th
and 5th degrees in minor. Data (0.7.2, music-theory#18).")

(defparameter +lowered-note-positions+
  '((:major) (:minor 5))
  "Per mode, the positions relative to the tonic of the notes of N that S4 takes
from S1 when reached by an augmented or diminished interval and left a semitone
down: none in major, the raised seventh in minor. Data (0.7.2, music-theory#18).")

(defparameter +turn-back-rises+ '(2 7)
  "The rises, in semitones, into the note before a run after which S4 (a) reads
the run's step down as the line turning back: a whole step (D E Eb D in A minor)
and a perfect fifth (A E Eb D, BWV 434). Other rises (a fourth, a sixth, an
octave) and every fall keep the leading tone. Data (0.7.3, music-theory#41).")

(defparameter +interval-rule-ambiguity+ 3/4
  "The least ambiguity of a note at which rule S5 (interval) decides it. Below it
the center prefers one spelling by more than 3 positions and S6 decides. Data
(0.5.1, music-theory#14).")

(defparameter +default-spelling-key+ "C major"
  "The key SPELL-MIDI uses without a KEY, and SPELL-SEQUENCE when it has no KEY and
DETECT-KEY returns NIL (KEY-NAME text). Data.")

;;; Kernel: exact positions on the line of fifths ---------------------------------

(defun %midi-list-p (object)
  "True for a proper list of MIDI numbers 0..127."
  (do ((tail object (rest tail)))
      ((atom tail) (null tail))
    (unless (typep (first tail) '(integer 0 127))
      (return nil))))

(defun %candidates (midi)
  "The line-of-fifths positions of MIDI's spellings, ascending: the f in -15..19 with
7f ≡ MIDI (mod 12), two or three, 12 apart."
  (loop for f from (- (mod (+ (* 7 midi) 15) 12) 15) to 19 by 12
        collect f))

(defun %position-pitch (fifths midi)
  "The SPELLED-PITCH at line-of-fifths position FIFTHS whose PITCH-MIDI is MIDI:
(12 60) is B#3, (-7 71) Cb5."
  (let* ((class (fifths-pitch-class fifths))
         (letter (pitch-class-name-letter class))
         (alter (pitch-class-name-alter class)))
    (make-spelled-pitch :letter letter :alter alter
                        :octave (1- (floor (- midi (aref +letter-semitones+ letter) alter) 12)))))

(defun %key-positions (key &optional (table +key-positions+))
  "The line-of-fifths positions of KEY's mode row in TABLE, a fresh list: K from
+KEY-POSITIONS+ (the default), N from +KEY-NOTE-POSITIONS+."
  (let ((tonic (pitch-fifths (key-tonic key))))
    (mapcar (lambda (offset) (+ tonic offset))
            (rest (assoc (key-mode key) table)))))

(defun %ambiguity (midi center)
  "d/6, d the distance from CENTER to the nearest integer f with 7f ≡ MIDI (mod 12)."
  (let ((r (mod (- center (mod (* 7 midi) 12)) 12)))
    (/ (min r (- 12 r)) 6)))

(defun %ambiguous-spelling (midi lo hi)
  "Rule S7: signal AMBIGUOUS-SPELLING for MIDI, midway between the positions LO and HI,
and return the position chosen. USE-VALUE takes a SPELLED-PITCH of MIDI (anything
else is a TYPE-ERROR); MUFFLE-WARNING, or a handler that declines, keeps HI."
  (or (restart-case
          ;; A literal SIGNAL form, so both restarts are associated with the condition.
          (signal 'ambiguous-spelling
                  :midi midi
                  :candidates (list (%position-pitch lo midi) (%position-pitch hi midi)))
        (use-value (value)
          :report "Spell the note with a SPELLED-PITCH of its MIDI number."
          :interactive (lambda ()
                         (format *query-io* "~&Spelled pitch to use: ")
                         (finish-output *query-io*)
                         (list (parse-pitch (read-line *query-io*))))
          (check-type value spelled-pitch)
          (unless (= midi (pitch-midi value))
            (error 'type-error :datum (pitch-midi value) :expected-type `(eql ,midi)))
          (pitch-fifths value))
        (muffle-warning ()
          :report "Keep the sharper spelling."
          hi))
      hi))

(defun %spell-choice (midi center key-notes before recent next approach leading lowered)
  "Rules S0-S7 (file header) for the MIDI number MIDI, the first that applies:
the line-of-fifths position chosen and the rule's keyword, :S0 .. :S7, as two values
(the deciding rule, file header). CENTER is the note's center c(i) (the mean of K
and the window, from %SPELL-NOTES) and KEY-NOTES
the key's notes N (S1). BEFORE is the note just before, (midi . position), or NIL:
PREVIOUS for SPELL-MIDI, note i-1 in a sequence. RECENT is the position of the latest
window note with MIDI's pitch class, or NIL. NEXT is the MIDI number of the first
note past the run, or NIL (always NIL for SPELL-MIDI). APPROACH is the MIDI number
of the latest note before BEFORE's run, or NIL. LEADING lists the positions of the
degrees whose leading tone S4 writes on a step down from them, LOWERED the positions
of N that S4 takes from S1 (+LEADING-TONE-DEGREE-POSITIONS+,
+LOWERED-NOTE-POSITIONS+, for the key).
S0 is also the run rule: a note with the MIDI number of the note just before it
belongs to that note's run and takes its spelling, so a run is decided once, at its
first note. S5 decides only from +INTERVAL-RULE-AMBIGUITY+ up. This is the one place
that holds the rules."
  (let* ((candidates (%candidates midi))
         (in-key (find-if (lambda (f) (member f key-notes)) candidates))
         (lo (find-if (lambda (f) (<= f center)) candidates :from-end t))
         (hi (find-if (lambda (f) (> f center)) candidates))
         (falls-p (eql next (1- midi)))
         (interval-p (and before (>= (%ambiguity midi center) +interval-rule-ambiguity+))))
    (flet ((near-before-p (f)
             (<= (abs (- f (cdr before))) 5)))
      (cond ((and before (= midi (car before))) (values (cdr before) :s0))
            ;; S4 before S1: a lowered note of N reached by an augmented or
            ;; diminished interval and falling a semitone takes the other
            ;; candidate, the one within 5 of the note before.
            ((and before falls-p (member in-key lowered) (not (near-before-p in-key))
                  (find-if #'near-before-p candidates))
             (values (find-if #'near-before-p candidates) :s4))
            (in-key (values in-key :s1))
            ((null hi) (values lo :s2))
            ((null lo) (values hi :s2))
            ((and recent (or (= recent lo) (= recent hi))) (values recent :s3))
            ;; S4, leading tone: a step down from a LEADING degree that does not
            ;; turn back (reached by a rise in +TURN-BACK-RISES+) is that
            ;; degree's leading tone, 5 positions above it.
            ((and before falls-p (= (car before) (1+ midi)) (member (cdr before) leading)
                  (not (and approach (member (- (car before) approach) +turn-back-rises+)))
                  (member (+ (cdr before) 5) candidates))
             (values (+ (cdr before) 5) :s4))
            ((eql next (1+ midi)) (values hi :s4))
            (falls-p (values lo :s4))
            ;; HI - LO = 12, so at most one of them lies within 5: "exactly one".
            ((and interval-p (near-before-p lo)) (values lo :s5))
            ((and interval-p (near-before-p hi)) (values hi :s5))
            ((< (- center lo) (- hi center)) (values lo :s6))
            ((> (- center lo) (- hi center)) (values hi :s6))
            (t (values (%ambiguous-spelling midi lo hi) :s7))))))

(defun %spell-notes (midis key window &optional seed)
  "Spell the MIDI numbers MIDIS in KEY with WINDOW notes of context: (values
positions ambiguities rules), three fresh lists as long as MIDIS; RULES holds each
note's deciding rule, %SPELL-CHOICE's second value. SEED, (midi . position) or
NIL, is a note spelled before MIDIS (SPELL-MIDI's PREVIOUS): it enters the window,
and so the center and rule S3, and it is the note before the first (S0, S5)."
  (let* ((offset (if seed 1 0))
         (n (+ offset (length midis)))
         (notes (make-array n))         ; MIDI numbers, SEED's first
         (spelled (make-array n))       ; positions, as spelled
         (sums (make-array (1+ n) :initial-element 0)) ; (svref sums j) = Σ spelled[0..j-1]
         (positions (%key-positions key))
         (key-notes (%key-positions key +key-note-positions+)) ; N, for S1
         (leading (%key-positions key +leading-tone-degree-positions+))
         (lowered (%key-positions key +lowered-note-positions+))
         (key-sum (reduce #'+ positions))
         (key-count (length positions))
         (chosen '())
         (ambiguities '())
         (rules '()))
    (when seed
      (setf (svref notes 0) (car seed)
            (svref spelled 0) (cdr seed)
            (svref sums 1) (cdr seed)))
    (replace notes midis :start1 offset)
    (loop for i from offset below n
          for midi = (svref notes i)
          for start = (max 0 (- i window))
          for center = (/ (+ key-sum (- (svref sums i) (svref sums start)))
                          (+ key-count (- i start)))
          for (position rule) = (multiple-value-list
                                 (%spell-choice
                                  midi center key-notes
                                  (and (plusp i) (cons (svref notes (1- i)) (svref spelled (1- i))))
                                  (loop for j from (1- i) downto start
                                        when (= (mod (svref notes j) 12) (mod midi 12))
                                          return (svref spelled j))
                                  (loop for j from (1+ i) below n
                                        unless (= midi (svref notes j))
                                          return (svref notes j))
                                  (and (> i 1)
                                       (loop for j from (- i 2) downto 0
                                             unless (= (svref notes j) (svref notes (1- i)))
                                               return (svref notes j)))
                                  leading
                                  lowered))
          do (setf (svref spelled i) position
                   (svref sums (1+ i)) (+ (svref sums i) position))
             (push position chosen)
             (push (%ambiguity midi center) ambiguities)
             (push rule rules))
    (values (nreverse chosen) (nreverse ambiguities) (nreverse rules))))

;;; Functions ----------------------------------------------------------------------

(defun spell-midi (midi &key key previous)
  "Spell MIDI in KEY after PREVIOUS (see the file header): (values pitch ambiguity
rule), RULE the keyword of the deciding rule. The note is spelled as a one-note
sequence after PREVIOUS, with a window of one."
  (check-type midi (integer 0 127))
  (check-type key (or null key))
  (check-type previous (or null spelled-pitch))
  (multiple-value-bind (positions ambiguities rules)
      (%spell-notes (list midi) (or key (parse-key +default-spelling-key+)) 1
                    (and previous (cons (pitch-midi previous) (pitch-fifths previous))))
    (values (%position-pitch (first positions) midi) (first ambiguities) (first rules))))

(defun spell-sequence (midis &key key (window 8))
  "Spell the MIDI numbers MIDIS in KEY (or the detected key), WINDOW notes of
context: (values pitches ambiguities rules), RULES each note's deciding rule (see
the file header)."
  (check-type midis (satisfies %midi-list-p) "a proper list of MIDI numbers 0..127")
  (check-type key (or null key))
  (check-type window (integer 0 *))
  (let ((key (or key
                 (car (first (detect-key (pitch-class-histogram midis :weight :count))))
                 (parse-key +default-spelling-key+))))
    (multiple-value-bind (positions ambiguities rules) (%spell-notes midis key window)
      (values (mapcar #'%position-pitch positions midis) ambiguities rules))))

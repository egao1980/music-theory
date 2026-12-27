;;;; 0.7.0: SPELLED-PITCH, PITCH-CLASS-NAME and INTERVAL are value-protocol
;;;; records. The octave is one byte, -128..127; interval steps and semitones
;;;; are -32767..32767.

(in-package #:music-theory/tests)

;;; Octave range -------------------------------------------------------------------

(deftest-parametrize octave-edges-parse
    ((text letter alter octave)
     ("C127" 0 0 127) ("C-128" 0 0 -128) ("B##127" 6 2 127) ("Cbb-128" 0 -2 -128))
  (ok (equalp (make-spelled-pitch :letter letter :alter alter :octave octave)
              (parse-pitch text))))

(deftest-parametrize octave-out-of-range-text
    ((text)
     ("C128") ("C-129") ("c999") ("C-1000") ("G123456789012345678901234567890"))
  (ok (signals-with-text (lambda () (parse-pitch text)) 'invalid-pitch text) text))

(deftest octave-out-of-range-values
  (dolist (octave '(128 -129 1000))
    (ok (signals-type (lambda () (funcall 'make-spelled-pitch :octave octave)) 'type-error)
        (format nil "constructor, octave ~D" octave)))
  (ok (typep 127 'octave))
  (ng (typep 128 'octave))
  (testing "computed octaves signal INVALID-PITCH"
    (ok (signals-type (lambda () (transpose-pitch (p "C127") (i "P8"))) 'invalid-pitch))
    (ok (signals-type (lambda () (transpose-pitch (p "C-128") (i "-m2"))) 'invalid-pitch))
    (ok (signals-type (lambda () (pitch-of-degree 1 (k "C major") :octave 1000)) 'invalid-pitch))
    (ok (equalp (p "B126") (transpose-pitch (p "C127") (i "-m2"))) "inside the range still works")))

;;; Value semantics ----------------------------------------------------------------

(deftest pitches-are-values
  (let ((a (p "F#4")) (b (make-spelled-pitch :letter 3 :alter 1 :octave 4)))
    (ok (value-protocol:value= a b))
    (ok (spelled-pitch= a b))
    (ok (equalp a b) "EQUALP still agrees")
    (ok (= (value-protocol:value-hash a) (spelled-pitch-hash b)))
    (ng (value-protocol:value= a (p "Gb4")) "enharmonic pitches are different values")
    (ok (equalp (p "F#5") (spelled-pitch-with a :octave 5)))
    (ok (equalp (p "F#4") a))
    (ok (equalp a (read-from-string (prin1-to-string a))) "#S still reads back"))
  (let* ((pitch (p "C4")) (kept pitch))
    (setf (spelled-pitch-octave pitch) 5)
    (ok (equalp (p "C5") pitch) "SETF stores an updated copy in the place")
    (ok (equalp (p "C4") kept)))
  (ok (pitch-class-name= (pc "Bb") (pitch-spelling (p "Bb2"))))
  (ok (value-protocol:value-record-p (pc "Bb"))))

;;; Flat vectors -------------------------------------------------------------------

(deftest pitch-vectors
  (ok (eq (flat-storage-p) (and (value-protocol:flat-p 'spelled-pitch) t))
      "letter, alter and octave all fit byte arrays")
  (ok (eq (flat-storage-p) (and (value-protocol:flat-p 'pitch-class-name) t)))
  (let* ((pitches (loop for letter below 7
                        nconc (loop for alter from -2 to 2
                                    nconc (loop for octave in '(-128 -1 0 4 9 127)
                                                collect (make-spelled-pitch :letter letter :alter alter
                                                                            :octave octave)))))
         (v (make-spelled-pitch-vector (length pitches))))
    (ok (equalp (p "C4") (spelled-pitch-vref v 0)) "the default element is C4")
    (loop for pitch in pitches
          for index from 0
          do (setf (spelled-pitch-vref v index) pitch))
    (ok (loop for pitch in pitches
              for index from 0
              always (equalp pitch (spelled-pitch-vref v index)))
        "every letter, alter and edge octave reads back")
    (ok (= (reduce #'+ pitches :key #'pitch-midi)
           (let ((sum 0))
             (value-protocol:do-value-vector ((spelled-pitch letter alter octave) v :result sum)
               (incf sum (+ (* 12 (1+ octave)) (aref #(0 2 4 5 7 9 11) letter) alter)))))
        "fields read straight from the vector give the same MIDI sum"))
  (let ((v (make-spelled-pitch-vector 3)))
    (spelled-pitch-vset v 1 6 1 -2)
    (ok (string= "B#-2" (pitch-name (spelled-pitch-vref v 1))))
    (incf (spelled-pitch-octave (spelled-pitch-vref v 1)) 6)
    (ok (string= "B#4" (pitch-name (spelled-pitch-vref v 1))))
    (ok (string= "C4" (pitch-name (spelled-pitch-vref v 0))))
    (ok (string= "C4" (pitch-name (spelled-pitch-vref v 2)))))
  (let ((v (make-pitch-class-name-vector 2 :initial-element (pc "Eb"))))
    (ok (equalp (pc "Eb") (pitch-class-name-vref v 1)))))

;;; Intervals ----------------------------------------------------------------------

(deftest interval-range
  (ok (typep 32767 'interval-size))
  (ng (typep 32768 'interval-size))
  (ng (typep -32768 'interval-size) "symmetric, so REVERSE-INTERVAL always fits")
  (dolist (arguments '((:steps 32768) (:steps -32768) (:semitones 32768) (:semitones 100000)))
    (ok (signals-type (lambda () (apply 'make-interval arguments)) 'type-error)
        (format nil "~S" arguments)))
  (testing "text"
    (ok (equalp (make-interval :steps 19110 :semitones 32760) (i "P19111"))
        "the widest perfect interval that fits")
    (dolist (text '("P19118" "M100000" "-P123456789012345678901234567890"))
      (ok (signals-with-text (lambda () (parse-interval text)) 'invalid-interval text) text))
    (ok (string= "P19111" (interval-name (i "P19111"))) "and it prints back"))
  (testing "every interval between pitches fits"
    (let ((widest (interval-between (p "Cbb-128") (p "B##127"))))
      (ok (= 1791 (interval-steps widest)))
      (ok (= 3075 (interval-semitones widest)))
      (ok (equalp (p "B##127") (transpose-pitch (p "Cbb-128") widest)))
      (ok (equalp (p "Cbb-128") (transpose-pitch (p "B##127") (reverse-interval widest)))))))

(deftest intervals-are-values
  (let ((a (i "M3")) (b (make-interval :steps 2 :semitones 4)))
    (ok (value-protocol:value= a b))
    (ok (interval= a b))
    (ok (equalp a b))
    (ok (= (interval-hash a) (value-protocol:value-hash b)))
    (ng (interval= a (i "d4")) "same semitones, different steps")
    (ok (equalp (i "m3") (interval-with a :semitones 3)))
    (ok (equalp a (read-from-string (prin1-to-string a)))))
  (ok (eq (flat-storage-p) (and (value-protocol:flat-p 'interval) t)))
  (let ((v (make-interval-vector 3)))
    (ok (equalp (i "P1") (interval-vref v 0)) "the default element is a unison")
    (interval-vset v 1 -4 -7)
    (ok (string= "-P5" (interval-name (interval-vref v 1))))
    (setf (interval-vref v 2) (i "P12"))
    (ok (equalp (i "P12") (interval-vref v 2)))
    (ok (equalp (p "G4") (transpose-pitch (p "C3") (interval-vref v 2))))))

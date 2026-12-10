(defpackage #:music-theory/bench
  (:use #:cl #:music-theory)
  (:local-nicknames (#:value #:value-protocol))
  (:export #:run))
(in-package #:music-theory/bench)

;;; A simple-vector of SPELLED-PITCH records against a SPELLED-PITCH-VECTOR.
;;; The records column is also what music-theory 0.6.0 did: its pitches were
;;; structs with the same three slots.
;;; (music-theory/bench:run) prints one table; each time is the best of three.

(defun full-gc () (trivial-garbage:gc :full t))

(defun bytes-consed ()
  #+sbcl (sb-ext:get-bytes-consed)
  #-sbcl nil)

(defun ms (function &optional (repeat 3))
  (let ((best nil))
    (dotimes (k repeat best)
      (let ((start (get-internal-real-time)))
        (funcall function)
        (let ((elapsed (/ (* 1000d0 (- (get-internal-real-time) start))
                          internal-time-units-per-second)))
          (when (or (null best) (< elapsed best)) (setf best elapsed)))))))

(defun megabytes (function)
  (let ((before (bytes-consed)))
    (funcall function)
    (and before (/ (- (bytes-consed) before) 1048576d0))))

(defun fill-records (v)
  (declare (type simple-vector v) (optimize speed))
  (dotimes (i (length v) v)
    (setf (svref v i)
          (make-spelled-pitch :letter (mod i 7) :alter (- (mod i 3) 1) :octave (mod i 9)))))

(defun fill-flat (v)
  (declare (type spelled-pitch-vector v) (optimize speed))
  (dotimes (i (value:value-vector-length v) v)
    (spelled-pitch-vset v i (mod i 7) (- (mod i 3) 1) (mod i 9))))

(defun midi-sum-records (v)
  (declare (type simple-vector v) (optimize speed))
  (let ((sum 0)
        (semitones #(0 2 4 5 7 9 11)))
    (declare (type fixnum sum) (type simple-vector semitones))
    (dotimes (i (length v) sum)
      (let ((p (svref v i)))
        (declare (type spelled-pitch p))
        (incf sum (+ (* 12 (1+ (spelled-pitch-octave p)))
                     (the fixnum (svref semitones (spelled-pitch-letter p)))
                     (spelled-pitch-alter p)))))))

(defun pitch-midi-sum-records (v)
  "The same sum through the library's PITCH-MIDI, one call an element."
  (declare (type simple-vector v))
  (let ((sum 0))
    (declare (type fixnum sum))
    (dotimes (i (length v) sum)
      (incf sum (the fixnum (pitch-midi (svref v i)))))))

(defun pitch-midi-sum-flat (v)
  (declare (type spelled-pitch-vector v))
  (let ((sum 0))
    (declare (type fixnum sum))
    (dotimes (i (value:value-vector-length v) sum)
      (incf sum (the fixnum (pitch-midi (spelled-pitch-vref v i)))))))

(defun midi-sum-flat (v)
  (declare (type spelled-pitch-vector v) (optimize speed))
  (let ((sum 0)
        (semitones #(0 2 4 5 7 9 11)))
    (declare (type fixnum sum) (type simple-vector semitones))
    (value:do-value-vector ((spelled-pitch letter alter octave) v :result sum)
      (incf sum (+ (* 12 (1+ octave)) (the fixnum (svref semitones letter)) alter)))))

(defun octave-up-records (v)
  (declare (type simple-vector v) (optimize speed))
  (dotimes (i (length v))
    (let ((p (svref v i)))
      (declare (type spelled-pitch p))
      (setf (svref v i) (spelled-pitch-with p :octave (1+ (spelled-pitch-octave p)))))))

(defun octave-up-flat (v)
  (declare (type spelled-pitch-vector v) (optimize speed))
  (value:do-value-vector ((spelled-pitch octave) v)
    (incf octave)))

(defun octave-down-records (v)
  (declare (type simple-vector v) (optimize speed))
  (dotimes (i (length v))
    (let ((p (svref v i)))
      (declare (type spelled-pitch p))
      (setf (svref v i) (spelled-pitch-with p :octave (1- (spelled-pitch-octave p)))))))

(defun octave-down-flat (v)
  (declare (type spelled-pitch-vector v) (optimize speed))
  (value:do-value-vector ((spelled-pitch octave) v)
    (decf octave)))

(defun transpose-records (v interval)
  "TRANSPOSE-PITCH on every element: a library call that takes and returns a record."
  (declare (type simple-vector v))
  (dotimes (i (length v))
    (setf (svref v i) (transpose-pitch (svref v i) interval))))

(defun transpose-flat (v interval)
  (declare (type spelled-pitch-vector v))
  (dotimes (i (value:value-vector-length v))
    (setf (spelled-pitch-vref v i) (transpose-pitch (spelled-pitch-vref v i) interval))))

(defun row (name records flat &optional (unit "ms"))
  (flet ((cell (number) (if number (format nil "~,1f" number) "-")))
    (format t "~40a ~10@a ~10@a ~a~%" name (cell records) (cell flat) unit)))

(defun run (&optional (n 1000000))
  (format t "~&music-theory ~a, value-protocol ~a~%~a ~a, ~a ~a~%~:d pitches, flat: ~a~%~%~40a ~10@a ~10@a~%"
          (asdf:component-version (asdf:find-system "music-theory"))
          (asdf:component-version (asdf:find-system "value-protocol"))
          (lisp-implementation-type) (lisp-implementation-version)
          (software-type) (machine-type)
          n (value:flat-p 'spelled-pitch) "" "records" "flat")
  (let ((records (make-array n :initial-element nil))
        (flat (make-spelled-pitch-vector n))
        (up (parse-interval "M2"))
        (down (parse-interval "-M2")))
    (row "fill" (ms (lambda () (fill-records records))) (ms (lambda () (fill-flat flat))))
    (row "fill, allocated"
         (megabytes (lambda () (fill-records records)))
         (megabytes (lambda () (fill-flat flat))) "MB")
    (full-gc)
    (row "sum of MIDI numbers, fields, 10 passes"
         (ms (lambda () (dotimes (k 10) (midi-sum-records records))))
         (ms (lambda () (dotimes (k 10) (midi-sum-flat flat)))))
    (assert (= (midi-sum-records records) (midi-sum-flat flat)
               (pitch-midi-sum-records records) (pitch-midi-sum-flat flat)))
    (row "the same through pitch-midi, 10 passes"
         (ms (lambda () (dotimes (k 10) (pitch-midi-sum-records records))))
         (ms (lambda () (dotimes (k 10) (pitch-midi-sum-flat flat)))))
    (row "through pitch-midi, allocated, 1 pass"
         (megabytes (lambda () (pitch-midi-sum-records records)))
         (megabytes (lambda () (pitch-midi-sum-flat flat))) "MB")
    ;; up then down, so repeated runs stay in the octave range
    (row "octave up, then down"
         (ms (lambda () (octave-up-records records) (octave-down-records records)))
         (ms (lambda () (octave-up-flat flat) (octave-down-flat flat))))
    (row "octave up, then down, allocated"
         (megabytes (lambda () (octave-up-records records) (octave-down-records records)))
         (megabytes (lambda () (octave-up-flat flat) (octave-down-flat flat))) "MB")
    (row "transpose-pitch M2 up, then down"
         (ms (lambda () (transpose-records records up) (transpose-records records down)))
         (ms (lambda () (transpose-flat flat up) (transpose-flat flat down))))
    (row "transpose-pitch, allocated"
         (megabytes (lambda () (transpose-records records up) (transpose-records records down)))
         (megabytes (lambda () (transpose-flat flat up) (transpose-flat flat down))) "MB")
    (assert (= (midi-sum-records records) (midi-sum-flat flat)))
    (setf flat nil)
    (full-gc)
    (let ((records-gc (ms #'full-gc)))
      (setf records nil flat (make-spelled-pitch-vector n))
      (fill-flat flat)
      (full-gc)
      (row "full GC with the data live" records-gc (ms #'full-gc)))
    (values)))

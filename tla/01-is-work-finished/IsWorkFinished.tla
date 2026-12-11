---- MODULE IsWorkFinished ----
(***************************************************************************)
(* Model of isWorkFinished (OpenCTI, domain/work.js L349):                *)
(*   const isWorkFinished = (expected, total) => total >= expected;       *)
(*                                                                         *)
(* expected = number of elements a work has to process                    *)
(* total    = number of elements already processed                        *)
(***************************************************************************)

EXTENDS Naturals          \* gives integers 0, 1, 2... and + - < >= ..

CONSTANT Max              \* largest value of expected to test (set in the .cfg)

VARIABLE expected
VARIABLE total

\* The OpenCTI function, copied as is (a definition, not a variable).
IsWorkFinished(e, t) == t >= e


\* Start: nothing processed yet, expected is any value from 0 to Max.
Init ==
    /\ total = 0
    /\ expected \in 0..Max

\* Process one more element, only while some are left (guard).
ProcessOne ==
    /\ total < expected
    /\ total' = (total + 1)
    /\ UNCHANGED expected


Next == ProcessOne


\* ---------------------------------------------------------------------
\* Rules to check (invariants: true in every state).
\* ---------------------------------------------------------------------
TotalNeverExceeds == total <= expected
\* Same check as TotalNeverExceeds in another form: it can only fail if total > expected.
FinishedMeansExactlyDone == IsWorkFinished(expected, total) => total = expected
====

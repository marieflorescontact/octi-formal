---- MODULE IsWorkFinished ----
(***************************************************************************)
(* Modèle de isWorkFinished (OpenCTI, domain/work.js L349) :              *)
(*   const isWorkFinished = (expected, total) => total >= expected;       *)
(*                                                                         *)
(* expected = nombre d'éléments qu'un work doit traiter                    *)
(* total    = nombre d'éléments déjà traités                               *)
(***************************************************************************)

EXTENDS Naturals          \* donne les entiers 0, 1, 2... et + - < >= ..

CONSTANT Max              \* plus grande valeur de expected à tester (dans le .cfg)

\* ---------------------------------------------------------------------
\* ÉTAPE 1 (à toi) : déclare les 2 variables du modèle.
\*   Syntaxe : VARIABLES a, b
\* ---------------------------------------------------------------------
VARIABLE expected
VARIABLE total

\* La méthode OCTI, recopiée telle quelle (c'est une définition, pas une variable).
IsWorkFinished(e, t) == t >= e


Init ==
    /\ total = 0
    /\ expected \in 0..Max

ProcessOne ==
    /\ total < expected
    /\ total' = (total + 1)
    /\ UNCHANGED expected


Next == ProcessOne


\* ---------------------------------------------------------------------
\* ÉTAPE 3 la règle à vérifier.
\* ---------------------------------------------------------------------
TotalNeverExceeds == total <= expected
FinishedMeansExactlyDone == IsWorkFinished(expected, total) => total = expected
====

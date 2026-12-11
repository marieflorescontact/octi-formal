
---------------------------- MODULE MergeLock ----------------------------
(***************************************************************************)
(* Modele simplifie de mergeEntities (middleware.ts, OpenCTI).            *)
(* Deux workers fusionnent en meme temps :                                 *)
(*   - w1 fusionne A dans B  (A sera supprimee)                            *)
(*   - w2 fusionne B dans A  (B sera supprimee)                            *)
(* Question : peut-on perdre les deux entites ?                            *)
(***************************************************************************)

CONSTANT UseLock   \* TRUE = avec lockResources, FALSE = sans verrou

VARIABLES
    existe,        \* entites qui existent dans la base
    verrous,       \* entites verrouillees dans Redis
    suppressions,  \* suppressions recentes (redisAddDeletions)
    etape          \* ou en est chaque worker

vars == <<existe, verrous, suppressions, etape>>

Workers == {"w1", "w2"}
Source  == [w1 |-> "A", w2 |-> "B"]
Cible   == [w1 |-> "B", w2 |-> "A"]
Parts(w) == {Source[w], Cible[w]}          \* participantIds

Init ==
    /\ existe = {"A", "B"}
    /\ verrous = {}
    /\ suppressions = {}
    /\ etape = [w \in Workers |-> "precheck"]

Aller(w, e) == etape' = [etape EXCEPT ![w] = e]

\* Lignes 18-21 : internalFindByIds, toutes les entites doivent exister
PreCheck(w) ==
    /\ etape[w] = "precheck"
    /\ IF Parts(w) \subseteq existe
         THEN Aller(w, "lock")
         ELSE Aller(w, "fini")              \* "Cannot access all entities"
    /\ UNCHANGED <<existe, verrous, suppressions>>

\* Ligne 37 : lockResources (+ verif des suppressions recentes dans redis.ts)
Lock(w) ==
    /\ etape[w] = "lock"
    /\ IF UseLock
         THEN /\ Parts(w) \cap verrous = {}           \* attend que ce soit libre
              /\ IF Parts(w) \cap suppressions = {}
                   THEN /\ verrous' = verrous \cup Parts(w)
                        /\ Aller(w, "load")
                   ELSE /\ UNCHANGED verrous           \* LockTimeoutError
                        /\ Aller(w, "fini")
         ELSE /\ UNCHANGED verrous
              /\ Aller(w, "load")
    /\ UNCHANGED <<existe, suppressions>>

\* Lignes 39-42 : recharge la cible, erreur si elle n'existe plus
Load(w) ==
    /\ etape[w] = "load"
    /\ IF Cible[w] \in existe
         THEN Aller(w, "merge")
         ELSE Aller(w, "unlock")            \* "Cannot access initial instance"
    /\ UNCHANGED <<existe, verrous, suppressions>>

\* Lignes 64 et 71 : mergeEntitiesRaw supprime la source + redisAddDeletions
Merge(w) ==
    /\ etape[w] = "merge"
    /\ existe' = existe \ {Source[w]}
    /\ suppressions' = suppressions \cup {Source[w]}
    /\ Aller(w, "unlock")
    /\ UNCHANGED verrous

\* Ligne 82 : finally -> lock.unlock()
Unlock(w) ==
    /\ etape[w] = "unlock"
    /\ verrous' = IF UseLock THEN verrous \ Parts(w) ELSE verrous
    /\ Aller(w, "fini")
    /\ UNCHANGED <<existe, suppressions>>

Next == \E w \in Workers :
    PreCheck(w) \/ Lock(w) \/ Load(w) \/ Merge(w) \/ Unlock(w)

Spec == Init /\ [][Next]_vars

\* La regle a verifier : on ne perd jamais les deux entites
AuMoinsUneSurvit == existe # {}

=============================================================================


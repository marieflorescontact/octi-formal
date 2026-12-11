
---------------------------- MODULE MergeLock ----------------------------
(***************************************************************************)
(* Simplified model of mergeEntities (middleware.ts, OpenCTI).           *)
(* Two workers merge at the same time:                                   *)
(*   - w1 merges A into B  (A will be deleted)                           *)
(*   - w2 merges B into A  (B will be deleted)                           *)
(* Question: can we lose both entities?                                  *)
(***************************************************************************)

CONSTANT UseLock   \* TRUE = with lockResources, FALSE = no lock

VARIABLES
    existe,        \* entities that exist in the database
    verrous,       \* entities locked in Redis
    suppressions,  \* recent deletions (redisAddDeletions)
    etape          \* current step of each worker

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

\* Lines 18-21: internalFindByIds, all entities must exist
PreCheck(w) ==
    /\ etape[w] = "precheck"
    /\ IF Parts(w) \subseteq existe
         THEN Aller(w, "lock")
         ELSE Aller(w, "fini")              \* "Cannot access all entities"
    /\ UNCHANGED <<existe, verrous, suppressions>>

\* Line 37: lockResources (+ check of recent deletions in redis.ts)
Lock(w) ==
    /\ etape[w] = "lock"
    /\ IF UseLock
         THEN /\ Parts(w) \cap verrous = {}           \* waits until free
              /\ IF Parts(w) \cap suppressions = {}
                   THEN /\ verrous' = verrous \cup Parts(w)
                        /\ Aller(w, "load")
                   ELSE /\ UNCHANGED verrous           \* LockTimeoutError
                        /\ Aller(w, "fini")
         ELSE /\ UNCHANGED verrous
              /\ Aller(w, "load")
    /\ UNCHANGED <<existe, suppressions>>

\* Lines 39-42: reload the target, error if it no longer exists
Load(w) ==
    /\ etape[w] = "load"
    /\ IF Cible[w] \in existe
         THEN Aller(w, "merge")
         ELSE Aller(w, "unlock")            \* "Cannot access initial instance"
    /\ UNCHANGED <<existe, verrous, suppressions>>

\* Lines 64 and 71: mergeEntitiesRaw deletes the source + redisAddDeletions
Merge(w) ==
    /\ etape[w] = "merge"
    /\ existe' = existe \ {Source[w]}
    /\ suppressions' = suppressions \cup {Source[w]}
    /\ Aller(w, "unlock")
    /\ UNCHANGED verrous

\* Line 82: finally -> lock.unlock()
Unlock(w) ==
    /\ etape[w] = "unlock"
    /\ verrous' = IF UseLock THEN verrous \ Parts(w) ELSE verrous
    /\ Aller(w, "fini")
    /\ UNCHANGED <<existe, suppressions>>

Next == \E w \in Workers :
    PreCheck(w) \/ Lock(w) \/ Load(w) \/ Merge(w) \/ Unlock(w)

Spec == Init /\ [][Next]_vars

\* Rule to check: we never lose both entities
AuMoinsUneSurvit == existe # {}

=============================================================================


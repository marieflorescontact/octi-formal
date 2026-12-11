---- MODULE DraftStatus ----
(***************************************************************************)
(* Model of the lifecycle of a draft workspace (OpenCTI):                 *)
(*   - created with draft_status = "open"   (draftWorkspace-domain.ts L391) *)
(*   - validateDraftWorkspace (L648-675):                                  *)
(*       refuses if draft_status is not "open"                  (L650)    *)
(*       then sets draft_status = "validated"                   (L667)    *)
(***************************************************************************)

\* No EXTENDS: this model has no numbers, only strings.

VARIABLE status           \* the draft_status of one draft

\* The two possible statuses in OpenCTI (draftStatuses.ts L1-2).
\* { ... } is a set: a group of values, without order or duplicates.
Statuses == {"open", "validated"}

\* A draft is always created "open" (draftWorkspace-domain.ts L391).
Init == status = "open"

\* Type invariant: status only takes allowed values.
TypeOK == status \in Statuses

\* validateDraftWorkspace: only from "open" (guard, L650),
\* then the draft becomes "validated" (L667).
\* Validating again throws an error in OpenCTI: here, the step just cannot happen.
Validate ==
    /\ status = "open"
    /\ status' = "validated"

Next == Validate

\* The whole system: start with Init, then every step is a Next.
Spec == Init /\ [][Next]_status

\* ---------------------------------------------------------------------
\* Rule about steps (action property): a validated draft never goes back
\* to open. Checked on two states in a row: status (before), status' (after).
\* Tested by adding a forbidden Reopen action: TLC reports the violation.
\* ---------------------------------------------------------------------
NeverReopens == [][ status = "validated" => status' = "validated" ]_status
====

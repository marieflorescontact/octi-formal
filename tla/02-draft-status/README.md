# 02 — DraftStatus

## OpenCTI code modeled

Commit `95d1f88`, `master` branch:

- [`draftStatuses.ts` L1-2](https://github.com/OpenCTI-Platform/opencti/blob/95d1f888729759e9f688bd2467693ad79e928280/opencti-platform/opencti-graphql/src/modules/draftWorkspace/draftStatuses.ts#L1-L2):
  the two statuses, `open` and `validated`.
- [`draftWorkspace-domain.ts` L391](https://github.com/OpenCTI-Platform/opencti/blob/95d1f888729759e9f688bd2467693ad79e928280/opencti-platform/opencti-graphql/src/modules/draftWorkspace/draftWorkspace-domain.ts#L391):
  a draft is created `open`.
- [`validateDraftWorkspace`, L648-675](https://github.com/OpenCTI-Platform/opencti/blob/95d1f888729759e9f688bd2467693ad79e928280/opencti-platform/opencti-graphql/src/modules/draftWorkspace/draftWorkspace-domain.ts#L648-L675):
  refuses if the draft is not `open` (L650), then sets it to `validated`
  (L667).

## What is modeled

- One variable, `status`, with the two OpenCTI values.
- A draft starts `open` (`Init`).
- `Validate`: only from `open` (guard, L650), goes to `validated` (L667).
- Two rules:
  - `TypeOK` (invariant): `status` is always `open` or `validated`.
  - `NeverReopens` (action property): a validated draft stays validated.

## What is not modeled

- Everything between the check (L650) and the write (L667): building the
  bundle, `createWork`, `pushBundleToWorker`.
- Two validations at the same time: the model treats `Validate` as one single
  step, while in the code the check (L650) and the write (L667) are separated
  by several `await`.
- Draft deletion, and the other mutations of a draft: only creation and
  `validateDraftWorkspace` change the status in this model.
- The validation counter `addDraftValidationCount` (model 03).

## Run TLC

```bash
cd tla/02-draft-status
java -cp ../../tools/tla2tools.jar tlc2.TLC -config DraftStatus.cfg DraftStatus.tla
```

## What I learned

### Step 1: initial state and type invariant

- `{"open", "validated"}` is a **set**: a group of values, without order or
  duplicates. Strings use double quotes.
- `TypeOK == status \in Statuses` is a **type invariant**: the variable only
  takes allowed values. TLA+ has no types, so we check them with a rule.
- No numbers, so no `EXTENDS Naturals`.
- Result: 1 state (`status = "open"`), nothing moves yet.

### Step 2: the Validate action

- Same shape as `ProcessOne` in model 01: a guard (`status = "open"`, L650)
  then the change (`status' = "validated"`, L667).
- A validated draft can do nothing more: deadlock again, expected, hence
  `CHECK_DEADLOCK FALSE`.
- Result: 2 states (`open`, `validated`), depth 2.

### Step 3: a rule about steps (action property)

- An invariant looks at **one state** (a photo). "Never goes back to open"
  needs **two states in a row** (before / after): it is an **action
  property**.
- `[][ A => B ]_status`: `[]` = "always, at every step"; `[ … ]_status` =
  "for every step where `status` changes"; `status` is the value before,
  `status'` the value after.
- `Spec == Init /\ [][Next]_status` describes the whole system in one formula.
  In the `.cfg`: `SPECIFICATION Spec` instead of `INIT` / `NEXT`, and
  `PROPERTY` instead of `INVARIANT` for a rule about steps.
- `=>` needs true/false on both sides: `"open" => "validated"` fails
  (`P was a string`). Compare instead: `status = "open"`.
- An error in OpenCTI (`throw`) is not a value in the model: it is a step
  that does not happen (the guard is false).

### Step 4: break it on purpose (mutation)

- Added a forbidden `Reopen` action (`validated` → `open`) with
  `Next == Validate \/ Reopen` (`\/` = "or").
- First version of the rule, `status = "open" => status' = "validated"`,
  did **not** catch it: it only looks at steps starting from `open`.
  **"false => anything" is always true** ("if it rains, I take my umbrella":
  on a sunny day, the promise is never broken).
- Fixed rule, `status = "validated" => status' = "validated"`: TLC reports
  `Action property NeverReopens is violated` with a 3-state trace
  (`open` → `Validate` → `validated` → `Reopen` → `open`).
- `TypeOK` saw nothing: each state alone is valid, only the **sequence** is
  wrong.
- After removing `Reopen`: no error, 2 states.

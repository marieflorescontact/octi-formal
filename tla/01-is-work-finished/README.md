# 01 — isWorkFinished

## OpenCTI code modeled

[`domain/work.js` L349](https://github.com/OpenCTI-Platform/opencti/blob/28f1ad5dc060af9179521eb5fa92d0f7892b0162/opencti-platform/opencti-graphql/src/domain/work.js#L349)
(commit `28f1ad5dc0`, `master` branch):

```js
const isWorkFinished = (expected, total) => total >= expected;
```

A *work* is a background job (an import, for example). `expected` is the
number of elements it has to process, `total` the number already processed.
The function says "finished" when `total >= expected`.

## What is modeled

- The `isWorkFinished` function, copied as is.
- `expected` is set at the start, between 0 and `Max` (3 in the `.cfg`).
- `total` starts at 0 and goes up by 1 at each step, while `total < expected`.
- Two rules: `TotalNeverExceeds` (total ≤ expected) and
  `FinishedMeansExactlyDone` (if "finished", then total = expected).

## What is not modeled

- `expected` **growing during** the work: `updateExpectationsNumber`
  ([work.js L448](https://github.com/OpenCTI-Platform/opencti/blob/28f1ad5dc060af9179521eb5fa92d0f7892b0162/opencti-platform/opencti-graphql/src/domain/work.js#L448)).
- Several workers processing in parallel (Redis counters).
- Multi-part works (`isMultiPartWork`, `isProcessed`).
- The `wait` / `progress` / `complete` status, errors, deletion of a work
  (`isWorkAlive`).

## Run TLC

```bash
cd tla/01-is-work-finished
java -cp ../../tools/tla2tools.jar tlc2.TLC -config IsWorkFinished.cfg IsWorkFinished.tla
```

## What I learned

### Step 1: the initial state

- `VARIABLE` and `VARIABLES` mean the same thing.
- A name (`Next`, `Init`…) is defined only once in a module, otherwise TLC
  rejects the file (`Multiple declarations or definitions`).
- `x = 3` gives a single starting value. `x \in 0..3` gives four, and TLC
  tries them all.
- `UNCHANGED <<a, b>>`: a and b keep their value. With this `Next`, TLC finds
  4 states (`expected` = 0, 1, 2, 3 and `total` = 0).
- An action without a condition can repeat forever: TLC never stops
  (10 million states in 3 seconds).

### Step 2: the "process one element" action

- A **guard** is just a condition without `'` in the `/\` list. No `IF`: in
  TLA+, `IF` always needs `THEN` and `ELSE`.
- `<=` instead of `<` let one element too many be processed (states
  `expected = 0, total = 1` and `expected = 3, total = 4`).
- Every variable must be stated in an action: it changes (`'`) or it stays
  (`UNCHANGED`).
- **Deadlock** = a state where no action is possible. By default, TLC reports
  it as an error. Here it is expected (a finished work stops), hence
  `CHECK_DEADLOCK FALSE` in the `.cfg`.
- TLC stops at the first error (`states left on queue` > 0).
- Result: 10 states, depth 4 (from `total = 0` to `total = 3` for
  `expected = 3`).

### Step 3: the rules (invariants)

- An invariant describes the **correct** situation, not the bug: TLC checks
  that it holds in every state.
- `A => B` reads "if A, then B". An operator with parameters is called with
  its arguments: `IsWorkFinished(expected, total)`.
- First counterexample: `expected = 0, total = 0` is "finished" without
  processing anything. This is not an OpenCTI bug: every work starts with
  `import_expected_number: 0`
  ([work.js L286](https://github.com/OpenCTI-Platform/opencti/blob/28f1ad5dc060af9179521eb5fa92d0f7892b0162/opencti-platform/opencti-graphql/src/domain/work.js#L286)),
  and `completed_number` falls back to 1 in that case
  ([work.js L534](https://github.com/OpenCTI-Platform/opencti/blob/28f1ad5dc060af9179521eb5fa92d0f7892b0162/opencti-platform/opencti-graphql/src/domain/work.js#L534)).
  **A counterexample means "my idea and the system disagree"**: sometimes the
  code is wrong, sometimes the rule is.
- **Tautology trap**: a first version of the second rule,
  `IsWorkFinished(expected, total) => total >= expected`, repeated the
  definition of `IsWorkFinished` (`t >= e => t >= e`). It always passes, so it
  proves nothing.
- **Break it on purpose to test a rule** (mutation testing): with `<=` back in
  the guard, `TotalNeverExceeds` and `FinishedMeansExactlyDone` catch the error
  (`expected = 0, total = 1`); the tautology saw nothing.
- On a single state, every rule about `isWorkFinished` comes down to
  "total ≤ expected". The interesting rules look at a sequence of states:
  "the work is always finished in the end" (needs *fairness*) and "once
  finished, it stays finished" (would fail if `expected` could grow).

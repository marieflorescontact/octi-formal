# octi-formal
Learning formal verification (TLA+) on OpenCTI code

One folder per model, from the simplest to the most complex. Each folder holds
the model (`.tla`), the TLC config (`.cfg`) and a README (the OpenCTI code
modeled, the limits of the model, what I learned).

| # | Model | OpenCTI code | Status |
|---|---|---|---|
| 01 | [IsWorkFinished](tla/01-is-work-finished) | `isWorkFinished` (work.js) | ✅ |
| 02 | [DraftStatus](tla/02-draft-status) | draft status `open` → `validated` | ✅ |
| 03 | DraftValidationCount | `addDraftValidationCount` (counter) | to do |
| 99 | [MergeLock](tla/99-merge-lock) | `mergeEntities` + Redis lock | final goal |

## Run TLC

From a model's folder:

```bash
java -cp ../../tools/tla2tools.jar tlc2.TLC -config X.cfg X.tla
```

`tools/tla2tools.jar` is not versioned: download it from
[the TLA+ releases](https://github.com/tlaplus/tlaplus/releases).

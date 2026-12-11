# octi-formal
Learning formal verification (TLA+) on OpenCTI code

Un dossier par modèle, du plus simple au plus complexe. Chaque dossier contient
le modèle (`.tla`), la config de TLC (`.cfg`) et un README (code OpenCTI
modélisé, limites du modèle, ce que j'ai appris).

| # | Modèle | Code OpenCTI | Statut |
|---|---|---|---|
| 00 | [Hello](tla/00-hello) | — (premier essai : un compteur) | ✅ |
| 01 | [IsWorkFinished](tla/01-is-work-finished) | `isWorkFinished` (work.js) | ✅ |
| 02 | DraftStatus | statut d'un draft `open` → `validated` | à venir |
| 03 | DraftValidationCount | `addDraftValidationCount` (compteur) | à venir |
| 99 | [MergeLock](tla/99-merge-lock) | `mergeEntities` + verrou Redis | objectif final |

## Lancer TLC

Depuis le dossier d'un modèle :

```bash
java -cp ../../tools/tla2tools.jar tlc2.TLC -config X.cfg X.tla
```

`tools/tla2tools.jar` n'est pas versionné : à télécharger depuis
[les releases TLA+](https://github.com/tlaplus/tlaplus/releases).

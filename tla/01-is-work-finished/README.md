# 01 — isWorkFinished

## Code OpenCTI modélisé

[`domain/work.js` L349](https://github.com/OpenCTI-Platform/opencti/blob/28f1ad5dc060af9179521eb5fa92d0f7892b0162/opencti-platform/opencti-graphql/src/domain/work.js#L349)
(commit `28f1ad5dc0`, branche `master`) :

```js
const isWorkFinished = (expected, total) => total >= expected;
```

Un *work* est une tâche de fond (un import, par exemple). `expected` est le
nombre d'éléments qu'il doit traiter, `total` le nombre déjà traités. La
fonction répond « fini » quand `total >= expected`.

## Ce qui est modélisé

- La fonction `isWorkFinished`, recopiée telle quelle.
- `expected` est fixé au départ, entre 0 et `Max` (3 dans le `.cfg`).
- `total` part de 0 et augmente de 1 à chaque pas, tant que `total < expected`.
- Deux règles : `TotalNeverExceeds` (total ≤ expected) et
  `FinishedMeansNoMoreExpected` (si « fini », alors total ≥ expected).

## Ce qui n'est pas modélisé

- `expected` qui **augmente pendant** le work : `updateExpectationsNumber`
  ([work.js L448](https://github.com/OpenCTI-Platform/opencti/blob/28f1ad5dc060af9179521eb5fa92d0f7892b0162/opencti-platform/opencti-graphql/src/domain/work.js#L448)).
- Plusieurs workers qui traitent en parallèle (compteurs Redis).
- Les works en plusieurs parties (`isMultiPartWork`, `isProcessed`).
- Le statut `wait` / `progress` / `complete`, les erreurs, la suppression d'un
  work (`isWorkAlive`).

## Lancer TLC

```bash
cd tla/01-is-work-finished
java -cp ../../tools/tla2tools.jar tlc2.TLC -config IsWorkFinished.cfg IsWorkFinished.tla
```

## Ce que j'ai appris

### Étape 1 : l'état de départ

- `VARIABLE` et `VARIABLES` sont synonymes.
- Un nom (`Next`, `Init`…) se définit une seule fois dans un module, sinon
  TLC refuse le fichier (`Multiple declarations or definitions`).
- `x = 3` donne une seule valeur de départ. `x \in 0..3` en donne quatre, et
  TLC les essaie toutes.
- `UNCHANGED <<a, b>>` : a et b gardent leur valeur. Avec ce `Next`, TLC trouve
  4 états (`expected` = 0, 1, 2, 3 et `total` = 0).
- Une action sans condition peut se répéter à l'infini : TLC ne s'arrête
  jamais (10 millions d'états en 3 secondes).

### Étape 2 : l'action « traiter un élément »

- Une **garde** est une simple condition sans `'` dans la liste des `/\`. Pas
  de `IF` : en TLA+, `IF` exige toujours `THEN` et `ELSE`.
- `<=` au lieu de `<` laissait traiter un élément de trop (états
  `expected = 0, total = 1` et `expected = 3, total = 4`).
- Chaque variable doit être dite dans une action : elle change (`'`) ou elle
  reste (`UNCHANGED`).
- **Deadlock** = un état où aucune action n'est possible. Par défaut, TLC le
  traite comme une erreur. Ici, c'est normal (un work fini s'arrête), donc
  `CHECK_DEADLOCK FALSE` dans le `.cfg`.
- TLC s'arrête à la première erreur (`states left on queue` > 0).
- Résultat : 10 états, profondeur 4 (de `total = 0` à `total = 3` pour
  `expected = 3`).

### Étape 3 : les règles (invariants)

- Un invariant décrit la situation **correcte**, pas le bug : TLC vérifie
  qu'il est vrai dans chaque état.
- `A => B` se lit « si A, alors B ». Un opérateur à paramètres s'appelle avec
  ses arguments : `IsWorkFinished(expected, total)`.
- Premier contre-exemple : `expected = 0, total = 0` est « fini » sans avoir
  rien traité. Ce n'est pas un bug d'OpenCTI : tout work naît avec
  `import_expected_number: 0`
  ([work.js L286](https://github.com/OpenCTI-Platform/opencti/blob/28f1ad5dc060af9179521eb5fa92d0f7892b0162/opencti-platform/opencti-graphql/src/domain/work.js#L286)),
  et `completed_number` retombe sur 1 dans ce cas
  ([work.js L534](https://github.com/OpenCTI-Platform/opencti/blob/28f1ad5dc060af9179521eb5fa92d0f7892b0162/opencti-platform/opencti-graphql/src/domain/work.js#L534)).
  **Un contre-exemple veut dire « mon idée et le système ne sont pas
  d'accord »** : parfois c'est le code qui a tort, parfois c'est la règle.
- **Piège de la tautologie** : `FinishedMeansNoMoreExpected` répète la
  définition de `IsWorkFinished` (`t >= e => t >= e`). Elle passe toujours,
  donc elle ne prouve rien.
- **Casser exprès pour tester une règle** : en remettant `<=` dans la garde,
  `TotalNeverExceeds` attrape l'erreur (`expected = 0, total = 1`), mais
  `FinishedMeansNoMoreExpected` ne voit rien.

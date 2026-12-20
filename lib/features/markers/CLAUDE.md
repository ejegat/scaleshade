# markers/ — pages prêtes, écran Apprentissage, export d'entraînement (7e, lot 2)

- `training_boxes.dart` (`kitTraining`, `kitTrainingProvider`, `PageTraining`, `readStepMarkers`) tire les boîtes
  de la saisie : marques de couleur, décalques posés (`decal_marker`, 10b), repères des pièces posées (`Placements.label*`, `PlacementLabels`), numéros
  et cadres d'étape lus dans les zones d'Eric (`stepMarks`, `frames` si Revell, dans `PageReadings`), lignes du
  tableau ; un doublon d'une boîte tracée (même sorte, recouvrement > 50 %) est écarté.
- Page **prête** = couverte par la saisie (des étapes, toutes vérifiées, chaque pièce posée avec sa boîte, chaque
  étape qui commence sur la page avec son numéro, tableau sans ligne à vérifier), ou tableau seul sans ligne à
  vérifier (`tableChecked`), ou vérifiée à la main avant le lot 2 (`verifiedAt`). Page **comptée** (`counted`) :
  étapes, tableau ou vérifiée à la main ; une couverture ou une page de décalcomanies ne compte pas.
- `training_overview.dart` (`trainingOverview`, `trainingOverviewProvider`, `KitTrainingSummary`) : par maquette
  qui a une notice, pages prêtes / comptées, étapes à vérifier (une étape sur deux pages compte une fois), pièces
  sans repère encadré, numéros à encadrer, lignes du tableau. Notice **complète** = des étapes et toutes les pages
  comptées prêtes ; sans étape, le total affiché est le nombre de pages.
- `training_screen.dart` : entrée « Apprentissage » en tête du rail (`core/navigation/home_shell.dart`) ;
  compteurs, tableau par maquette (lien vers l'onglet Pastilles, ou Étapes si la notice n'est pas découpée),
  bouton « Exporter N pages (.zip) » (`SwatchButton`, seul sur l'écran).
- `PageMarkers` et `ManualPages.verifiedAt` : **lecture seule** depuis le lot 2 (écran Repères supprimé, plus rien
  ne les écrit) ; gardés car la base d'Eric contient des repères tracés à la main que la saisie ne couvre pas.
  Les repères `isProposed` restants ne sont jamais exportés. Les clés `codeMarks` / `partLabels` des anciennes
  lectures ne sont plus lues.
- `training_export.dart` (7e-2) : pages prêtes de **toutes** les maquettes ; `.zip` Ultralytics (`data.yaml`,
  `images/`, `labels/` `classe cx cy l h`, `pages.csv` pour séparer les notices entre entraînement et validation
  sur le PC ; colonne `checked` = `markers` si vérifiée à la main, sinon `entry`), classe = `MarkerKind.index`
  (`stepRef` = 7, renvois `StepLinks` du lot 7, source `TrainingSource.stepLink` ; ajouter une classe à la fin) ;
  écrit dans un isolate (`archive`), partagé par `share_plus`.
- Repère de pièce trouvé à la pose : voir `placements/label_box.dart`.
- Détecteur à venir (§7 de `docs/specs_lecture_auto.md`) : il proposera marques et pièces dans l'écran de pose.

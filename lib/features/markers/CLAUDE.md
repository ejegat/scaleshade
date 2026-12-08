# markers/ — pages vérifiées, écran Repères, export d'entraînement (7e)

- `training_boxes.dart` (`kitTraining`, `kitTrainingProvider`, `PageTraining`) tire les boîtes de la saisie :
  marques de couleur, repères des pièces posées (`Placements.label*`), numéros et cadres d'étape lus dans les zones
  d'Eric, lignes du tableau ; un doublon d'une boîte tracée (même sorte, recouvrement > 50 %) est écarté.
- Page **prête** = vérifiée à la main (`verifiedAt`) ou couverte par la saisie : des étapes, toutes vérifiées,
  chaque pièce posée avec sa boîte, chaque étape qui commence sur la page avec son numéro, tableau sans ligne à
  vérifier. Une page de tableau seul se vérifie à la main.
- L'écran Repères montre ces boîtes en trait plein (non modifiables) et ce qui manque ; `propose` ne propose plus
  ce que la saisie encadre.
- `PageMarkers` (sorte `MarkerKind`, boîte en fractions, `isProposed`), `ManualPages.verifiedAt`. `proposedMarkers`
  tire les boîtes de la lecture enregistrée (`stepMarks`, `frames` si Revell, `codeMarks`, `partLabels`) ;
  `MarkerRepository.propose` seulement sur une page sans repère et non vérifiée ; `move`/`setKind` valident ;
  `setVerified` lève `ProposedMarkersLeft`.
- `markers_screen.dart` réutilise `ZoneEditor` (`minSide`, `maxZoom`, `zoneColor` : boîtes sans étiquette,
  couleur par sorte, tracées à l'extérieur avec un liseré blanc).
- `training_export.dart` (7e-2) : bouton « Exporter » de l'écran Repères, pages vérifiées de **toutes** les
  maquettes ; `.zip` Ultralytics (`data.yaml`, `images/`, `labels/` `classe cx cy l h`, `pages.csv` pour séparer
  les notices entre entraînement et validation sur le PC), classe = `MarkerKind.index` ; écrit dans un isolate
  (`archive`), partagé par `share_plus`.
- Repère de pièce trouvé à la pose : voir `placements/label_box.dart`.
- Détecteur à venir (§7 de `docs/specs_lecture_auto.md`) : il proposera marques et pièces dans l'écran de pose.

# workbench/ — établi : reprise, arrivée sur une étape, étape en cours, pièces peintes

- `painted_parts.dart` : états peinte, bloquante, partielle, plus tard, sans couleur. Une pièce est peinte quand
  toutes ses couleurs de pose le sont.
- Alerte « pièce non peinte » en arrivant sur une étape (`arrival_dialog.dart`) : « elle est peinte » ou « à peindre ».
- Reprise (`resume_screen.dart`) : couleurs manquantes de l'étape en cours et de la suivante via `resolveScheme`.
- Compte les couleurs via `placementsProvider` (`PlacedSwatch`, une entrée par couleur) ; `KitProgress` reçoit
  aussi `placedPartsProvider` (pièces montées sans couleur).
- Avant / après montage (lot 6) : `KitProgress.paintAfterOf` / `markPaintAfterOf`, `beforeOf`, `afterOf` (reports
  d'étapes précédentes compris), `marksAfterOf` (sans case), `partsOf`, `fittedBare`, `dueOnArrival` (couleurs
  « avant » de l'étape + « après » d'étapes précédentes non cochées) ; `blocking` = `dueOnArrival` de l'étape en
  cours ; `meanwhile` et `upcoming` seulement en « avant » ; `stepsText` dit « après l'étape N ». Étape en cours
  (`step_screen.dart`) : panneau en trois sections ; état « bloquante » des pièces peintes = `dueOnArrival`.
- Renvois (lot 7) : `stepReminders` (`steps/step_links.dart`) en tête du panneau de l'étape et dans la question à
  l'arrivée (`StepReminder`, dans `arrival_dialog.dart` ; le dialogue écoute `stepLinksProvider` lui-même : pas
  de lecture asynchrone avant de l'ouvrir). Aucun changement d'ordre (lot 8).

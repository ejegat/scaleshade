# workbench/ — établi : planning, arrivée sur une étape, étape en cours, pièces peintes

- `painted_parts.dart` : états peinte, bloquante, partielle, plus tard, après l'étape N (`afterStep`, `waitingFor` :
  couleurs « après » d'une étape pas terminée, lot 8), sans couleur. Une pièce est peinte quand toutes ses
  couleurs de pose le sont.
- Alerte « pièce non peinte » en arrivant sur une étape (`arrival_dialog.dart`) : « elle est peinte » ou « à peindre ».
- Établi (lot 10, `workbench_screen.dart`, `WorkbenchScreen`) : seul écran d'une maquette en cours (liste des
  maquettes, « Lancer la maquette »). En-tête (`progressLine`), onglets `WorkbenchView` : Planning
  (`PlanningView`) et `PaintedPartsView` (`painted_parts_view.dart`, `PartsView` : par grappe, par couleur, liste ;
  ex-écran 8). Garde l'étape choisie (`_chosen`) : `openStep` (`step_screen.dart`) rend l'étape montrée au retour
  (flèche « Retour au planning », `PopScope` pour le retour système). « À prévoir » (`ahead_panel.dart`) :
  `_Missing` (lot 12 : ce que débloque chaque peinture à acheter, `unblockText`, `unblocksShown` = 3 puis « et N
  autres » ; codes sans peinture à part), `blocking`, puis `meanwhile` ou `upcoming` avec « Séance ».
- Compte les couleurs via `placementsProvider` (`PlacedSwatch`, une entrée par couleur) ; `KitProgress` reçoit
  aussi `placedPartsProvider` (pièces montées sans couleur).
- Avant / après montage (lot 6) : `KitProgress.paintAfterOf` / `markPaintAfterOf`, `beforeOf`, `afterOf` (reports
  d'étapes précédentes compris), `marksAfterOf` (sans case), `partsOf`, `fittedBare`, `dueOnArrival` (lot 8 :
  couleurs « avant » de l'étape + « après » d'une étape **terminée** montée sur elle, `prerequisitesOf` ;
  `alsoDone` pour une étape tout juste terminée) ; `blocking` = `dueOnArrival` de l'étape en cours ; `meanwhile`
  (toute étape non terminée, et « après » déjà disponibles) et `upcoming` (étapes suivantes non terminées) ;
  `stepsText` dit « après l'étape N » et « les étapes 4, 7 et 8 ». Étape en cours
  (`step_screen.dart`) : panneau en trois sections ; état « bloquante » des pièces peintes = `dueOnArrival`.
- Renvois (lot 7) : `stepReminders` (`steps/step_links.dart`) en tête du panneau de l'étape et dans la question à
  l'arrivée (`StepReminder`, dans `arrival_dialog.dart` ; le dialogue écoute `stepLinksProvider` lui-même : pas
  de lecture asynchrone avant de l'ouvrir).
- Planning (lot 8) : `KitProgress` reçoit les renvois → `tree` (`steps/assembly_tree.dart`), `order`
  (`AssemblyOrder`, ordre personnel), `ordered`, `current` (première non terminée dans cet ordre), `nextAfter`,
  `isDone`, `isAvailable` (« après » débloqué quand l'étape cible est terminée), `unfinishedBefore`, `coloursOf`,
  `marksOfSwatch`, `stepsUsing`, `marksOf`. `finish_step.dart` : `finishStep` (garde-fou `FinishStepDialog`,
  `setStepsDone`, bandeau « Annuler »), utilisé par le panneau et par « Étape terminée ». `planning_layout.dart`
  (colonnes = ordre personnel, lignes des sous-ensembles sans chevauchement, testé) ; `planning_view.dart`
  (`PlanningView` : filtre `_ColourFilter` en pastilles, bandeau `_band` à hauteur fixe glissé à l'horizontale
  (clé `planning-tree-scroll`, fondu à droite, `_reveal`, « Étape en cours »), arbre `_Tree` + `_LinesPainter`,
  cases à tirets `_DashedOutline` pour les sous-ensembles, `_StepPanel` (« Ouvrir l'étape N » = action principale),
  `_ColourPanel`) ;
  `colour_session.dart` (`ColourSession` : groupes ready / after / done ; `ColourSessionScreen` : groupe figé à la
  première apparition, `setPainted` + « Annuler »).
- Assemblage sans peinture (lot 11) : `KitProgress.paintFree` (non terminée, couleurs « avant » toutes peintes, aucune
  marque « avant » sans pièce de sa couleur à l'étape), `readyToMount` (étapes juste avant terminées + `dueOnArrival` vide), `paintFreeSteps`,
  `readyToMountSteps` (ordre personnel), `afterSwatchesOf`. `ahead_panel.dart` : `assemblyIcon` (`Icons.extension`,
  seule icône du lot), `paintFreeText`, groupe « À monter sans attendre » (`readyShown` = 3, sans l'étape en cours)
  et « Voir les N étapes sans peinture » (`onShowAssembly`). `planning_view.dart` : `_assemblyOnly` (choix unique
  avec `_swatchId`), onglet « Assemblage seul » dans `_ColourFilter`, `_StepBox.paintFree` / `ready` (« prêt »),
  `_StepPanel._assemblyLine`.
- Étapes bloquées (lot 12) : `kitProgressProvider` passe `toBuy` (`SwatchReview.toBuy` du schéma actif, jamais
  mélange ni code sans peinture) ; `KitProgress.reachable` / `reachableSteps`, `blockedBy` (couleurs de
  `dueOnArrival` à acheter, étape atteignable), `blockingSwatchesOf`, `blockedSteps`, `unblocks` ; `paintFree` est
  faux pour une étape bloquée. « Commandée » se lit à l'affichage (`_orderedOf` dans `planning_view.dart`,
  `lineOfPaint(...).isOrdered`). `planning_view.dart` : filtre `_Only` (assembly, blocked) avec `_swatchId`, onglet
  « Bloquées », `_StepBox.missing` / `ordered` (« ✕ 99 »), `_StepPanel._blockedLine`, `_unlinkedLine` ;
  `blockedText` dans `ahead_panel.dart`.

# workbench/ — établi : reprise, arrivée sur une étape, étape en cours, pièces peintes

- `painted_parts.dart` : états peinte, bloquante, partielle, plus tard, après l'étape N (`afterStep`, `waitingFor` :
  couleurs « après » d'une étape pas terminée, lot 8), sans couleur. Une pièce est peinte quand toutes ses
  couleurs de pose le sont.
- Alerte « pièce non peinte » en arrivant sur une étape (`arrival_dialog.dart`) : « elle est peinte » ou « à peindre ».
- Reprise (`resume_screen.dart`) : couleurs manquantes de l'étape en cours et de la suivante via `resolveScheme`.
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
  (`PlanningView` : filtre, arbre `_Tree` + `_LinesPainter`, `_OwnOrder`, `_StepPanel`, `_ColourPanel`) ;
  `colour_session.dart` (`ColourSession` : groupes ready / after / done ; `ColourSessionScreen` : groupe figé à la
  première apparition, `setPainted` + « Annuler »). L'écran 8 ouvert depuis une étape revient avec l'étape à
  ouvrir (`Navigator.pop(context, stepId)`).

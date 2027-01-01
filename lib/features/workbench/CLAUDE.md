# workbench/ — établi : planning, arrivée sur une étape, étape en cours, pièces peintes

Règles (sous-ensembles, sans peinture, prête, atteignable, bloquée) : `docs/decisions.md`, « Établi et planning ».

- Schéma actif (brique 9) : poses, marques et décalques viennent des providers `resolved…` de `palette/scheme.dart`,
  jamais de ceux de `placements/` ; des ids de couleurs négatifs sont ceux d'une variante. Le dialogue « abîmé » garde les
  ids de l'original et montre les couleurs de la variante.
- Pièce à répartir (9b) : une ligne par couleur possible, même id, mention « à répartir » (`PlacedSwatch.toShare`). Deux
  couches de notes ; « Original | Variante » dans la barre si une variante est active.
- `kit_progress.dart` (`KitProgress`, tout calculé, rien de stocké ; testé dans `test/planning_test.dart`) :
  - données : `kitProgressProvider` (`workbench_providers.dart`) passe étapes, poses (`PlacedSwatch`, une entrée par
    couleur), pièces posées sans couleur, marques, renvois et `toBuy` (`SwatchReview.toBuy` du schéma actif) ;
  - arbre et ordre : `tree` (`steps/assembly_tree.dart`), `order` (`AssemblyOrder`), `ordered`, `current`
    (première non terminée dans l'ordre personnel), `nextAfter`, `isDone`, `unfinishedBefore` ;
  - avant / après montage : `paintAfterOf` / `markPaintAfterOf`, `beforeOf`, `afterOf` (reports compris),
    `marksAfterOf`, `isAvailable`, `dueOnArrival` (couleurs « avant » de l'étape + « après » d'une étape terminée
    montée sur elle ; `alsoDone` pour une étape tout juste terminée) ;
  - « À prévoir » : `blocking` (`dueOnArrival` de l'étape en cours), `meanwhile`, `upcoming`, `stepsText` ;
  - montage : `paintFree`, `reachable`, `readyToMount`, `blockedBy`, `blockingSwatchesOf`, listes `paintFreeSteps`,
    `reachableSteps`, `readyToMountSteps`, `blockedSteps` (ordre personnel), `unblocks`, `afterSwatchesOf` ;
  - couleurs : `swatchesOn`, `coloursOf`, `marksOf`, `marksOfSwatch`, `stepsUsing`, `perSwatch`, `partsOf`,
    `fittedBare`.
- `workbench_screen.dart` (`WorkbenchScreen`) : seul écran d'une maquette en cours. En-tête (`progressLine`),
  onglets `WorkbenchView` : Planning et `PaintedPartsView`. Garde l'étape choisie (`_chosen`) ; `openStep`
  (`step_screen.dart`) rend l'étape montrée au retour (`PopScope` pour le retour système).
- `planning_view.dart` (`PlanningView`) : état du planning (étape choisie, `_swatchId`, `_only`) et bandeau `_band`
  (clé `planning-tree-scroll`, `_reveal`, légende). Le reste dans des fichiers séparés (lot 15) :
  - `planning_filter.dart` (`PlanningFilter` : « Toutes », `PlanningOnly.assembly`, `.blocked`, `.decals`, puis les
    couleurs ; choix unique) ;
  - `planning_tree.dart` (`PlanningTree` + `_LinesPainter`, `_StepBox` (icône `assemblyIcon`, « prêt », « ✕ 99 » /
    camion), `_DashedOutline`, `_MarkingBox` (« MF »), `DecalMark` (losange), `PlanningOnly`, mesures lues par le
    bandeau : `treeLeft`, `treeHeight`, `treeBoxWidth`, `treePadding`) ;
  - `planning_step_panel.dart` (`PlanningStepPanel` : `_blockedLine`, `_assemblyLine`, `_unlinkedLine`, couleurs,
    `_SessionLine`, `_place` pour avancer un sous-ensemble ; « Ouvrir l'étape N » = action principale) ;
  - `planning_colour_panel.dart` (`PlanningColourPanel`), `planning_marking.dart` (`PlanningMarkingPanel`) ;
  - `planning_text.dart` : textes purs (`subassemblySpan`, `takenText`, `decalsText`, `colourName`).
  « Commandée » se lit à l'affichage (`orderedPaints`, `workbench_providers.dart` :
  `purchaseListProvider.lineOfPaint(...).isOrdered`).
- `planning_layout.dart` : colonnes = ordre personnel, lignes des sous-ensembles sans chevauchement (testé).
- `ahead_panel.dart` (`AheadPanel`, « À prévoir ») : `_Missing` (ce que débloque chaque peinture à acheter,
  `unblockText`, `unblocksShown` puis « et N autres » → filtre « Bloquées » ; codes sans peinture à part), à
  peindre avant l'étape en cours, `meanwhile` ou `upcoming` avec « Séance », « À monter sans attendre »
  (`readyShown`, « Voir les N étapes sans peinture » → filtre). `assemblyIcon`, `paintFreeText`, `blockedText`.
- `finish_step.dart` : `finishStep` (garde-fou `FinishStepDialog`, `setStepsDone`, bandeau « Annuler »), pour le
  panneau et « Étape terminée ».
- `colour_session.dart` : `ColourSession` (groupes ready / after / done), `ColourSessionScreen` (groupe figé à la
  première apparition, `setPainted` + « Annuler »).
- `arrival_dialog.dart` : alerte « pièce non peinte » à l'arrivée (« elle est peinte » / « à peindre ») et rappels
  des renvois (`stepReminders` de `steps/step_links.dart` ; le dialogue écoute `stepLinksProvider` lui-même : pas
  de lecture asynchrone avant de l'ouvrir).
- `step_screen.dart` : étape en cours, panneau en trois sections (avant / à assembler / après) ; état « bloquante »
  des pièces = `dueOnArrival`.
- `painted_parts.dart` / `painted_parts_view.dart` : états peinte, bloquante, partielle, plus tard, après l'étape N
  (`afterStep`, `waitingFor`), sans couleur ; vues par grappe, par couleur, liste.
- Décalques (brique 10c-1, `decal_block.dart`) : `decalsOfStep` (schéma actif + « tous », ordre imprimé),
  `DecalBlock` (rappels vernis, une ligne par pose : toucher = `setApplied`, appui long = `showDamagedDialog` →
  `DamageChoice` : `NotDamaged` ou `Damaged(outcome, sheetId, number, swatchIds)` → `DecalRepository.setDamaged`),
  `decalStateText`. `step_screen.dart` : les marquages du schéma actif suivent les étapes (`StepKind.marking`,
  `_markingPanel`, « Marquage terminé ») ; `arriveAtStep` ne pose pas de question pour un marquage ; `_decalsLeftOk`
  avant de terminer ; `toggleDecalAt` / `markDecalDamaged` servent aussi à la séance. Dialogue abîmé :
  « + Nouvelle couleur » (`addSwatch(addedForDecal: true)`, schéma actif ou « tous » seulement, retirée par son id
  si non gardée à la fermeture). `KitProgress`
  ne connaît toujours que le montage.
- Séances décalques (10c-2) : `decal_sessions.dart` (`decalSessions`, pur, testé dans `test/decal_sessions_test.dart` ;
  `DecalSession` : `stepIds`, `marking`, `decals` hors reliés, `title` ; `markingsOfScheme` ;
  `decalSessionsProvider`, regroupement par `Kits.groupDecalSessions`). `decal_session_screen.dart`
  (`openDecalSession`, trois moments, un `DecalBlock` par étape sans rappels vernis). `ahead_panel.dart` :
  `_DecalSessions` (« Séances décalques », interrupteur « Regrouper », « Séance »). Planning : filtre
  `PlanningOnly.decals`, case « MF » / « MF B » après la dernière colonne, `PlanningMarkingPanel` pour un marquage
  choisi.
- Besoins des décalques (10d-1) : `missingDecalSuppliesProvider` / `suppliesText` (`decal_sessions.dart`) ;
  « Il manque … » sous « Séances décalques » (camion si tout est commandé) et au moment concerné de la séance.
  Aucun blocage d'étape.
- Fichier `part` (lot 14) : `step_marking.dart` (mixin `_StepMarking` de `step_screen.dart` : `_decalsLeftOk`,
  `_finishMarking`, `_markingPanel`).
- Planning par séances (lot 17, `docs/specs_seances.md`), vue par défaut ; `PlanningMode` et la séance choisie sont
  gardés par `WorkbenchScreen` :
  - `session_plan.dart` (Dart pur, `test/session_plan_test.dart`) : `planSessions` → `SessionPlan` (`sessions`, `loop` =
    étapes qui s'attendent, ce que les données actuelles ne permettent pas) ; `AssemblySession` (groupes par couleur
    débloquée), `PaintingSession` (`due` = pour débloquer la suite, `ahead` = en avance). Peinture n suit Montage n ;
    pas de Montage 1 si rien n'est montable au départ.
  - `session_tasks.dart` : `sessionPlanOf(progress, reviews:, memory:)`, `planSteps`, `planPaints`, `lightToDark`.
    `SessionMemory` : ce qui restait à l'ouverture de l'établi garde sa place une fois fait.
  - `session_progress.dart` (`SessionProgress`) : séance en cours, titres, textes, à acheter, `sessionOfStep`.
  - `sessions_view.dart` (liste) et `session_panel.dart` (détail, seul bouton principal) ; `test/sessions_view_test.dart`.
  - Arbre par séance : `session_graph.dart` (`SessionGraph` : `columns`, `links`, `before` / `after` ; un lien d'étape à
    étape est omis quand une couleur fait le pont) et `session_tree.dart` (`SessionTree`). `PlanningMode` : `sessions`,
    `sessionTree`, `stepTree` (`PlanningView`). `sessionsReady` : ne rien montrer tant que les données se chargent.
  - « Monter d'abord » (17c) : `session_suggestions.dart` (`mountFirst`, pur : replanifie avec `paintAfter` de
    `sessionPlanOf` et garde ce qui gagne sans rien retarder ; `offersLeft` retire refus et doublons) ;
    `kept_before.dart` (`MountFirstRepository` : `mountFirst` / `keepBefore` rendent leur annulation, `isKeptBefore`) ;
    `_offers` de `session_panel.dart`, textes dans `SessionProgress.offerText`.
  - Marques : `KitProgress.isLooseMark` (sans pièce de sa couleur à l'étape), `isMarkDone`, `ColourMarks.isPainted`
    (version 39), `PlacementRepository.setMarksPainted`, cochées dans `colour_session.dart`.
  - Test d'écran qui écrit en base : préparer les données sans ouvrir de flux drift (`watch….first`) dans `setUp`, sinon
    l'écran ne se met plus à jour et l'attente ne finit jamais.

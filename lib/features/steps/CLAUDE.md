# steps/ — découpage des étapes

- Numéros toujours continus, une zone par page et par étape ; supprimer ou recadrer une page efface ses zones.
- `zone_editor.dart` est générique (`EditorZone`, `EditorMark`), partagé avec l'écran du tableau des couleurs (`reading/colour_table_screen.dart`).
- `StepRepository.setStepVerified` : toutes les zones de l'étape ; couper ou fusionner une étape la remet à vérifier.
  Une étape sur deux pages se vérifie d'un seul bouton.
- Avant de supprimer une étape (`deleteStep`, `removeEmptySteps`) : `releasePaintAfter` remet les couleurs et marques
  reportées vers elle sur l'étape de leur pose (lot 6) ; `mergeSteps` les passe sur l'étape gardée.
- Renvois d'étape (lot 7, `step_links.dart`) : `StepLinkRepository` (`addLink`, `updateBox`, `deleteLink`,
  `restoreLink`, `setStartsSubassembly`), `stepLinksProvider(kitId)`, `stepLinkRefusal`, `isOutOfOrder`,
  `stepReminders` (établi), `boxAround` / `scaledBox`. Cascade sur les deux étapes ; `mergeSteps` rattache les
  renvois à l'étape gardée (renvoi vers lui-même supprimé, case de la première étape) ; `splitZone` les répartit
  par le centre du cadre ; `hasOwnSteps` compte marques, renvois et cases.
- Arbre de montage (lot 8, `assembly_tree.dart`, Dart pur, testé sur la Shelby et la Platz) : `assemblyTree(steps,
  links)` → `AssemblyTree` (`mainLine`, `subassemblies` avec `takers` : un sous-ensemble peut être repris par
  plusieurs étapes, `previousOf`, `takenUpAt`, `prerequisitesOf`, `blockOf`) ; règle dans `docs/decisions.md`.
  `AssemblyOrder` : ordre personnel à partir de `BuildSteps.mountAfterStepId` (première étape d'un sous-ensemble,
  version 28), `placesFor`, `manualPlaceOf`, `movedAfter`. `StepRepository.setStepsDone`, `setMountAfter`,
  `resetMountOrder` / `restoreMountOrder` ; `releasePaintAfter` vide aussi les places vers une étape supprimée,
  `mergeSteps` les passe sur l'étape gardée, `setStartsSubassembly(false)` vide la place.
- Marquage final (brique 10a, `marking_steps.dart`) : une page « Page de marquage » appartient entière à l'étape de
  marquage de son schéma (`BuildSteps.kind = marking`, `scheme`, null = tous), une zone pleine page par page ; une
  étape de marquage peut couvrir plusieurs pages. Numéros à partir de `markingStepBase` (100000), jamais affichés ni
  renumérotés : `watchSteps`, `orderedStepIds`, `hasOwnSteps`, `replaceWithProposedSteps` et l'export d'apprentissage
  ne voient que le montage ; `markingStepsProvider` lit le marquage. Une page qui a des zones d'étape est refusée
  (`PageHasStepsException`) ; tracer sur une page de marquage aussi (`MarkingPageException`). Recadrer une page garde
  sa zone de marquage ; `removeEmptySteps` supprime aussi une étape de marquage sans page.

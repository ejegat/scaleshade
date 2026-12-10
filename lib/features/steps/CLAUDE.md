# steps/ — découpage des étapes

- Numéros toujours continus, une zone par page et par étape ; supprimer ou recadrer une page efface ses zones.
- `zone_editor.dart` est générique (`EditorZone`, `EditorMark`), partagé avec l'écran Repères (`markers/`).
- `StepRepository.setStepVerified` : toutes les zones de l'étape ; couper ou fusionner une étape la remet à vérifier.
  Une étape sur deux pages se vérifie d'un seul bouton.
- Avant de supprimer une étape (`deleteStep`, `removeEmptySteps`) : `releasePaintAfter` remet les couleurs et marques
  reportées vers elle sur l'étape de leur pose (lot 6) ; `mergeSteps` les passe sur l'étape gardée.
- Renvois d'étape (lot 7, `step_links.dart`) : `StepLinkRepository` (`addLink`, `updateBox`, `deleteLink`,
  `restoreLink`, `setStartsSubassembly`), `stepLinksProvider(kitId)`, `stepLinkRefusal`, `isOutOfOrder`,
  `stepReminders` (établi), `boxAround` / `scaledBox`. Cascade sur les deux étapes ; `mergeSteps` rattache les
  renvois à l'étape gardée (renvoi vers lui-même supprimé, case de la première étape) ; `splitZone` les répartit
  par le centre du cadre ; `hasOwnSteps` compte marques, renvois et cases.

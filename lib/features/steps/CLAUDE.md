# steps/ — découpage des étapes

- Numéros toujours continus, une zone par page et par étape ; supprimer ou recadrer une page efface ses zones.
- `zone_editor.dart` est générique (`EditorZone`, `EditorMark`), partagé avec l'écran Repères (`markers/`).
- `StepRepository.setStepVerified` : toutes les zones de l'étape ; couper ou fusionner une étape la remet à vérifier.
  Une étape sur deux pages se vérifie d'un seul bouton.

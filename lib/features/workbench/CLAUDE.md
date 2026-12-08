# workbench/ — établi : reprise, arrivée sur une étape, étape en cours, pièces peintes

- `painted_parts.dart` : états peinte, bloquante, partielle, plus tard, sans couleur. Une pièce est peinte quand
  toutes ses couleurs de pose le sont.
- Alerte « pièce non peinte » en arrivant sur une étape (`arrival_dialog.dart`) : « elle est peinte » ou « à peindre ».
- Reprise (`resume_screen.dart`) : couleurs manquantes de l'étape en cours et de la suivante via `resolveScheme`.
- Compte les couleurs via `placementsProvider` (`PlacedSwatch`, une entrée par couleur).

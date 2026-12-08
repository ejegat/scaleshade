# palette/ — pastilles, schéma, bilan

- `scheme.dart` : `resolveScheme` (original seulement avant la brique 9 : schéma de la maquette + pastilles
  communes, triées) et `resolvedSchemeProvider` (null tant qu'il charge). Palette, « Lancer la maquette »
  (`kits/launch_dialog.dart`), Reprise (couleurs manquantes de l'étape en cours et de la suivante) et besoins
  passent par lui. Tout nouvel écran qui montre une couleur aussi.
- `manualPaintId` = peinture citée ; `paintId` = choix d'Eric, null = proposition automatique recalculée à chaque
  changement de stock (`palette_review.dart`).
- `Kits.scheme` ; pastille `scheme` null = commune. Numéros de pastilles continus.
- Brique 9 (variantes) : lire `docs/specs_variantes.md` avant de toucher ce dossier.

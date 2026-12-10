# palette/ — pastilles, schéma, bilan

- `scheme.dart` : `resolveScheme` (original seulement avant la brique 9 : schéma de la maquette + pastilles
  communes, triées) et `resolvedSchemeProvider` (null tant qu'il charge). Palette, « Lancer la maquette »
  (`kits/launch_dialog.dart`), établi (étapes bloquées par une peinture à acheter, lot 12) et besoins
  passent par lui. Tout nouvel écran qui montre une couleur aussi.
- `manualPaintId` = peinture citée ; `paintId` = choix d'Eric, null = proposition automatique recalculée à chaque
  changement de stock (`palette_review.dart`).
- `Kits.scheme` ; pastille `scheme` null = commune. Numéros de pastilles continus.
- Brique 9 (variantes) : lire `docs/specs_variantes.md` avant de toucher ce dossier.
- `SwatchReview.toBuy` (manquante avec une peinture du catalogue : jamais mélange, deux couches ni code sans
  peinture) et `isUnlinkedCode` (code inconnu du catalogue, à lier), lot 12.

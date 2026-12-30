# palette/ — pastilles, schéma, bilan

- `scheme.dart` : `resolveScheme(…, variants, variantId)` → `ResolvedScheme` (`all`, `byOriginal`, `variant`, `colours` =
  `SchemeColours`, voir `variants/CLAUDE.md`). `schemeProvider((kitId, variantId))` pour un schéma précis,
  `resolvedSchemeProvider` pour le schéma actif (null tant qu'il charge) ; `resolvedPartsProvider`,
  `resolvedPlacementsProvider`, `resolvedMarksProvider`, `resolvedDecalsProvider` : poses, marques et décalques du
  schéma actif, à lire à la place des providers de `placements/` hors préparation ; `activeSchemeNoteProvider` (nom
  affiché en tête), `reviewerProvider`. Palette, « Lancer la maquette »
  (`kits/launch_dialog.dart`), établi (étapes bloquées par une peinture à acheter, lot 12) et besoins
  passent par lui. Tout nouvel écran qui montre une couleur aussi.
- Une couleur « un vers plusieurs » (9b) compte toutes ses cibles tant qu'elle n'est pas répartie ; `byOriginal` les
  rassemble (« XF-7 ou XF-8 »).
- `manualPaintId` = peinture citée ; `paintId` = choix d'Eric, null = proposition automatique recalculée à chaque
  changement de stock (`palette_review.dart`).
- `Kits.scheme` ; pastille `scheme` null = commune. Numéros de pastilles continus.
- `setScheme` (schéma A/B/C) remet `Kits.activeVariantId` à null. Une couleur de variante touchée dans la Palette ouvre
  sa Correspondance. Lire `docs/specs_variantes.md` avant de toucher ce dossier.
- Numéro affiché : `swatch.label` (`5a`, `V1`), jamais `number` ; tri par `compareSwatches`.
- `SwatchReview.toBuy` (manquante avec une peinture du catalogue : jamais mélange, deux couches ni code sans
  peinture) et `isUnlinkedCode` (code inconnu du catalogue, à lier), lot 12.

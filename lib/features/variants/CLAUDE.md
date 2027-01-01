# variants/ — variantes de schéma (brique 9)

Spec : `docs/specs_variantes.md` (état et écarts : §10) ; choix : `docs/decisions.md`, « Variantes de schéma ».

- Une variante n'enregistre que des écarts. Ordre de résolution d'une pose : écart de pose → correspondance → original.
- `variant_data.dart` (pur) : `VariantData`, `SchemeColours` (`targetsOf`, `isSplit`, `isToShare`, `isToCheck`, `isReplaced`, `retouchColours`, `partsOf`,
  `marksOf`, `decalsOf`, `swatches`…). On passe par `palette/scheme.dart`, jamais par ces tables dans un écran.
- **Ids négatifs** : une couleur propre à la variante est un `VariantSwatch` (sous-classe de `PaletteSwatch`) d'id
  −`VariantColours.id` ; une couleur de retouche se présente comme un `PlacementColour` d'id
  −`VariantPlacementColours.id`. Ne jamais les écrire dans une table de l'original.
- `SwatchLabel.label` (`5a`, `V1`), `compareSwatches` pour l'ordre.
- `variant_repository.dart` : `VariantRepository` (`create`, `duplicate`, `rename`, `choose` règle aussi `Kits.scheme`, `delete` →
  `VariantSnapshot` pour `restore`, `replaceColour`, `replaceBySwatch`, `keepColour`, `choosePot`, `addColour`,
  `retouch`, `resetPlacement`, `setDecalHidden`, `keepSheetFor`, `deleteUnusedColours`), `maxVariants` = 4.
- `variant_painting.dart` : `setPaintedColours` ; « peinte » vaut pour la pièce, dans tous les schémas.
- Écrans : `variants_screen.dart` (Schémas), `matching_screen.dart` (Correspondance), `target_dialog.dart`
  (`showTargetDialog` → `ColourTarget` ou `SwatchTarget`), `retouch_tool.dart` (`RetouchTool`, outil Peinture de
  l'écran de pose), `kit_schemes_section.dart`.
- Un vers plusieurs (9b) : plusieurs lignes `VariantSwatchTargets` par pastille (l'original peut en être une). Sans
  écart, la pose montre toutes les cibles **sous le même id** de `PlacementColour` (`PlacedPart.unsettled`,
  `PlacedSwatch.toShare`). Répartie = `VariantPlacements.origin` `split`, retouchée = `edit`. Dépôt : `addTarget`,
  `changeTarget`, `removeTarget`, `share`, `shareMark`, `keepOwn` ; `_followMatching` réaligne les `split` après tout
  changement de correspondance (`VariantSnapshot.reshared` = remises à répartir), jamais les `edit`.
- `isToCheck` : couleurs de l'original ≠ `originalColours`, ou lignes ≠ `colourCount`. `marksOf(marks, placed)` rend une
  entrée par couleur (même id) ; `isLooseMark` = aucune pièce de l'étape n'a sa couleur.
- `sharing.dart` : `sharingProvider((kitId, variantId))` → `Sharing` (`toShare`, `toCheck`, `countOf`), la file du passage
  guidé. `RetouchTool` (`guided`) la parcourt : `next()`, `action`, `tapPart`, `tapMark`, `penColours`.
- Notes par variante : table `VariantNotes`, voir `manual/CLAUDE.md`.
- Comparaison (9c) : `comparison.dart` (`compareSchemes` pur, `comparisonProvider`, `comparisonDocument` pour l'export
  Markdown), `comparison_view.dart` (onglet de `variants_screen.dart`). `VariantRepository.duplicate` : toute nouvelle table
  ou colonne d'écart doit y être copiée (`KeptPaintsBefore` aussi, lot 17c).
- « Monter d'abord » accepté (lot 17c) : `paintAfter(variantId, poses, couleur, étape)`, une retouche par pose, un seul
  `VariantSnapshot` à annuler. `KeptPaintsBefore.variantId` n'a pas de clé étrangère : supprimer puis annuler garde les refus.
- Tests : `test/variants_test.dart`, `test/variant_screens_test.dart`.

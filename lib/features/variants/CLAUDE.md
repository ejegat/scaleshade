# variants/ — variantes de schéma (brique 9a)

Spec : `docs/specs_variantes.md` (état et écarts : §10) ; choix : `docs/decisions.md`, « Variantes de schéma ».

- Une variante n'enregistre que des écarts. Ordre de résolution d'une pose : retouche → correspondance → original.
- `variant_data.dart` (pur) : `VariantData`, `SchemeColours` (`targetOf`, `isReplaced`, `retouchColours`, `partsOf`,
  `marksOf`, `decalsOf`, `swatches`…). On passe par `palette/scheme.dart`, jamais par ces tables dans un écran.
- **Ids négatifs** : une couleur propre à la variante est un `VariantSwatch` (sous-classe de `PaletteSwatch`) d'id
  −`VariantColours.id` ; une couleur de retouche se présente comme un `PlacementColour` d'id
  −`VariantPlacementColours.id`. Ne jamais les écrire dans une table de l'original.
- `SwatchLabel.label` (`5a`, `V1`), `compareSwatches` pour l'ordre.
- `variant_repository.dart` : `VariantRepository` (`create`, `rename`, `choose` règle aussi `Kits.scheme`, `delete` →
  `VariantSnapshot` pour `restore`, `replaceColour`, `replaceBySwatch`, `keepColour`, `choosePot`, `addColour`,
  `retouch`, `resetPlacement`, `setDecalHidden`, `keepSheetFor`, `deleteUnusedColours`), `maxVariants` = 4.
- `variant_painting.dart` : `setPaintedColours` ; « peinte » vaut pour la pièce, dans tous les schémas.
- Écrans : `variants_screen.dart` (Schémas), `matching_screen.dart` (Correspondance), `target_dialog.dart`
  (`showTargetDialog` → `ColourTarget` ou `SwatchTarget`), `retouch_tool.dart` (`RetouchTool`, outil Peinture de
  l'écran de pose), `kit_schemes_section.dart`.
- Pas encore là : un vers plusieurs, passage guidé, notes par variante (9b) ; dupliquer, comparaison (9c).
  `VariantMarkTargets` est lue mais jamais écrite.
- Tests : `test/variants_test.dart`, `test/variant_screens_test.dart`.

# catalog/ — catalogue des peintures et correspondances

- `CatalogRepository` ; `match_repository.dart` (`MatchIndex`, deux sens).
- `paint_tile.dart` : `PaintChoiceCard` (ligne à choisir, sur `PaintCard` de `core/widgets`), `ConfidenceChip`,
  `MatchConfidencePanel`, `SectionTitle`, `PickerHint`.
- Recherche : `lib/core/utils/text_search.dart` (ignore casse, accents, tirets, points).
- Catalogue de départ : `core/database/starter_catalog.dart` ; nouvelle marque sur une base existante = migration
  avec `seedStarterCatalog(this, brands: {...})`.

# catalog/ — catalogue des peintures et correspondances

- `CatalogRepository` ; `match_repository.dart` (`MatchIndex`, deux sens).
- `paint_tile.dart` : `PaintTile` est remplacé par `PaintCard` / `PaintChoiceCard` (core/widgets) ; ne plus l'utiliser.
- Recherche : `lib/core/utils/text_search.dart` (ignore casse, accents, tirets, points).
- Catalogue de départ : `core/database/starter_catalog.dart` ; nouvelle marque sur une base existante = migration
  avec `seedStarterCatalog(this, brands: {...})`.

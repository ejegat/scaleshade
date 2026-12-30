# Catalogue de peintures (données)

Mis à jour le 30/12/2026 (noms Tamiya LP-17, LP-18 et LP-26 corrigés). Copie détaillée des sources : projet claude.ai, `specs/SOURCES_catalogue_peintures.md`.

## Fichiers

| Fichier | Rôle |
| --- | --- |
| `assets/data/paints_catalog.json` | catalogue complet : 2 489 peintures Tamiya, Vallejo, Mr. Hobby, Revell, Citadel |
| `tools/catalog/build_catalog.py` | script qui le reconstruit (hors appli, Python 3, sans dépendance) |
| `tools/catalog/citadel_web.txt` | gammes Citadel actuelles (gamme, référence GW, nom), lues par le script |

Reconstruire : cloner https://github.com/Arcturus5404/miniature-paints dans un dossier à part, puis
`python -I tools/catalog/build_catalog.py <miniature-paints>/paints assets/data`.

## Format

```json
{
  "schema": "scaleshade.paints/1",
  "generated": "2026-12-10",
  "total": 2489,
  "counts": { "Tamiya / Acrylic Mini": 105, "...": 0 },
  "paints": [
    {
      "brand": "Revell", "range": "Email Color", "code": "302", "name": "Black",
      "hex": "#141519", "finish": "Silk", "refs": ["RAL 9005"],
      "source": "revell.de+arcturus", "colorEstimated": true, "addedVsArcturus": true
    }
  ]
}
```

- `brand`, `range`, `code`, `name` correspondent à `Brands.name`, `Paints.range`, `Paints.code`, `Paints.name`.
  Clé unique : marque + gamme + code (comme `Paints.uniqueKeys`).
- `hex` : `#RRGGBB`, à convertir en ARGB (`0xFF000000 | rgb`) pour `Paints.color`. Couleur indicative.
- `finish` : seulement pour Revell (Gloss, Matt, Silk, Metallic, Clear).
- `sku` : seulement pour Citadel, référence Games Workshop (`CIT24-14`), informatif.
- `refs` : références FS / RAL / RLM / BS / ANA (189 peintures), pour une future table `paint_standard_refs`.
- `colorEstimated` : couleur estimée à la main ; `addedVsArcturus` : ajout par rapport à la base Arcturus.
- `source`, `colorEstimated`, `addedVsArcturus` : informatifs, pas à stocker.

## Conventions

- Noms de gammes alignés sur `starter_catalog.dart` : Tamiya X et XF dans « Acrylic Mini », Vallejo « Model Color »,
  Mr. Hobby « Mr. Color » (codes `C28`). Toutes les références du catalogue de départ s'y retrouvent.
- Revell : code = numéro seul, comme sur les notices (« 9 », « 302 », « 730 »).
- Citadel (« Warhammer Colour » depuis 2026) : pas de numéro sur les pots ni dans les guides, donc code = nom
  (« Nuln Oil »). Gammes : Base, Layer, Shade, Contrast, Dry, Technical, Air, Spray. Gammes arrêtées
  (Foundation, Glaze, Shades Gloss) exclues. Couleur des Shades : teinte vue sur blanc, pas celle du pot.
- Humbrol n'est pas dans le fichier : les peintures Humbrol du catalogue de départ restent telles quelles.
- Noms différents du catalogue de départ : 70.882, 70.887, 70.889, 70.894 (anciens noms Vallejo) et C28
  (« Black Iron » → « Steel ») prennent le nom du fichier (Eric, 10/12/2026 ; migration 29).

## Import dans l'appli

- `lib/core/database/catalog_import.dart` : `parseCatalog` (JSON → peintures), `importCatalog` (ajoute les
  marques et peintures absentes, `insertOrIgnore` sur marque + gamme + code : une peinture présente n'est jamais
  modifiée). Seuls `brand`, `range`, `code`, `name`, `hex` sont stockés.
- À la création de la base : catalogue de départ (Humbrol compris) puis import complet. Migration 29 : renomme
  les 5 peintures ci-dessus, puis import complet (les peintures de départ supprimées reviennent : choix d'Eric).
- Migration 30 : `linkSwatchesToCatalog` relie les pastilles sans peinture à la peinture de leur code (même règle
  que la lecture du tableau : nombre seul → Revell, et seulement sur une maquette Revell ; mélanges non reliés).
- Migration 31 : import de Citadel (374 peintures), pastilles reliées de nouveau. Migration 38 : retire « .jpeg » à la fin de
  trois noms Tamiya (LP-17, LP-18, LP-26), erreur de la source ; le script les nettoie aussi et un test le vérifie.
- Corriger un nom ou une teinte déjà importés demande une migration : `importCatalog` ne modifie rien d'existant.
- Un nouveau fichier sur une base existante demande une migration qui relance `importCatalog`, puis
  `linkSwatchesToCatalog`.

# stock/ — stock de peintures et consommables (brique 8.1, écran de référence du style « Nuancier »)

- `StockRepository` : `addPaintPots`, `addConsumable`, `addConsumablePots`, `setCounts`, `openPot` → `OpenPotResult`, `finishPot`,
  `remove`/`restore`, `isNeededByActiveKit` ; `StockLine` (peinture ou consommable).
- `pot_count.dart` : `total`, `hasPot` = au moins un pot, `stockText` (« 3 pots dont 1 ouvert », « vide »).
- Migrations : 17 → 19 garde les nombres (fermés = pots − ouverts) ; 18 (un état, livrée un soir) → 19 : un pot
  par état, vide = 0.
- Toute entrée en stock passe par `_bought`, qui efface les marques d'achat de l'article (`shopping/`).

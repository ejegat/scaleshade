# stock/ — stock de peintures et consommables (brique 8.1, écran de référence du style « Nuancier »)

- `StockRepository` : `addPaintPots`, `addConsumable`, `addConsumablePots`, `setCounts`, `openPot` → `OpenPotResult`, `finishPot`,
  `remove`/`restore`, `isNeededByActiveKit` ; `StockLine` (peinture ou consommable).
- `pot_count.dart` : `total`, `hasPot` = au moins un pot, `stockText` (« 3 pots dont 1 ouvert », « vide »).
- Migrations : 17 → 19 garde les nombres (fermés = pots − ouverts) ; 18 (un état, livrée un soir) → 19 : un pot
  par état, vide = 0.
- Toute entrée en stock passe par `_bought`, qui efface les marques d'achat de l'article (`shopping/`) ; un
  consommable d'un type de décalques efface aussi la ligne « au choix » de ce type.
- Type des consommables (brique 10d-1) : `consumable_kinds.dart` (`decalSupplyKinds`, libellés, `genericLabel`
  « Assouplissant (au choix) », `genericKindOf`, `supplyOf` = un consommable du type avec un pot, sinon vide) ;
  `consumable_dialog.dart` (`showConsumableDialog` : nom, type, pots si nouveau) ; `updateConsumable` (nom et type,
  refuse un doublon) ; `addConsumablePots` d'une ligne au choix crée « Vernis mat » du bon type.
- Planches du commerce (brique 10d-2) : `decal_sheets.dart` (`DecalSheetRepository` : `watchAftermarket` →
  `SheetEntry` (maquette, décalques posés hors repères reliés, pages de notice, marque d'achat ; flux par `customSelect(...).watch()`),
  `addSheet`, `updateSheet`, `setState`, `setToBuy`, `leaving`, `assign` / `deleteSheet` (emportent décalques
  posés et pages de notice, rendent les fichiers à effacer), `setNoticePages`, `releaseSheetsOf` (appelé par
  `KitRepository.deleteKit`) ; `sheetTitle`, `sheetDetails`, `sheetStateText`). `decal_sheets_view.dart`
  (`DecalSheetsView` : liste + fiche `_SheetCard` ; actions partagées avec la fiche maquette : `addSheet`,
  `assignSheet` avec confirmation, `chooseKit`, `importSheetNotice`, `deleteSheet`, `sheetStatus`).
  `sheet_dialog.dart` (`showSheetDialog`). Catégorie `_Kind.decals` de `stock_screen.dart`.

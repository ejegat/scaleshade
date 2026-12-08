# shopping/ — liste d'achats (brique 8.3, faite le 08/12/2026, à valider)

- Liste **calculée, non stockée**, par `purchase_list.dart` (`purchaseList`, `purchaseListProvider`) : besoins
  (`kitNeedsProvider`) des maquettes en préparation ou en cours (`isActiveKit`) sans pot, une ligne par article
  (`PurchaseLine`, clé `articleKey` : `p:id` ou `c:` + `searchKey`, `uses` par maquette), plus les `PurchaseMarks`.
- `purchase_repository.dart` : `addFree` (article libre, `addedByHand`), `order` (`orderedAt`), `orderInstead`
  (« Je ne trouve pas » → « Choisir » : `insteadOfPaintId`, la ligne demandée passe dans la commande),
  `cancelOrder` (un article libre revient à acheter), `receive` (pots fermés ; l'équivalent devient la peinture
  choisie des pastilles `swatchesToSwitch`).
- Toute entrée en stock (`StockRepository._bought`, peinture ou consommable par son nom, `addConsumablePots`)
  efface les marques de l'article. Codes sans peinture regroupés par maquette.
- Palette, « Lancer la maquette », Reprise et étape ne font plus qu'y renvoyer (`openShoppingList`).
- `shopping_screen.dart` en style « Nuancier » (`StatusTone.ordered`).
- `shopping_list.dart` (`byBrand` avec « Consommables », `alternativesFor`, Markdown), `shopping_pdf.dart` (page de
  téléphone, police Inter) : export provisoire jusqu'à la 8.4 (export générique). Export via `core/export/`
  (`markdownTable`, `shareFile`).
- Règles détaillées : `docs/decisions.md` (« Peintures et achats »).

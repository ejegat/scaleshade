# shopping/ — liste d'achats et commandés (brique 8, validée le 08/12/2026 ; écran « Commandé » : lot 5 d'ergonomie)

- Liste **calculée, non stockée**, par `purchase_list.dart` (`purchaseList`, `purchaseListProvider`) : besoins
  (`kitNeedsProvider`) des maquettes en préparation ou en cours (`isActiveKit`) sans pot, une ligne par article
  (`PurchaseLine`, clé `articleKey` : `p:id` ou `c:` + `searchKey`, `uses` par maquette), plus les `PurchaseMarks`.
  Besoin générique des décalques (10d-1) : `PurchaseLine.kind`, libellé « Vernis mat (au choix) » (sa marque
  d'achat porte ce libellé, `genericKindOf`), texte `supplyDetails`. Planche du commerce à acheter (10d-2) :
  `PurchaseLine.sheet` (`SheetEntry`), clé `s:id`, groupe « Décalques » de `byBrand`, `lineBrand` / `lineIcon`,
  « Reçu » sans pots (la marque part, la planche est en stock).
- `purchase_repository.dart` : `addFree` (article libre, `addedByHand`), `order` (`orderedAt`), `orderInstead`
  (« Je ne trouve pas » → « Choisir » : `insteadOfPaintId`, la ligne demandée passe dans la commande),
  `cancelOrder` (un article libre revient à acheter), `receive` (pots fermés ; l'équivalent devient la peinture
  choisie des pastilles `swatchesToSwitch`), `receiveAll` (« Tout réceptionner », une transaction).
- Deux écrans (lot 5 d'ergonomie) : `shopping_screen.dart` (à acheter et codes sans peinture, « Commandé » envoie
  la ligne dans l'autre écran) et `ordered_screen.dart` (« Commandé » : `byOrderDay` regroupe par jour de commande,
  réception sur la ligne même ou sur toute la commande, une seule réception ouverte à la fois pour garder une
  seule `SwatchButton` ; `orderedCountProvider` donne le chiffre de l'icône du rail, `home_shell.dart`).
  Texte sous le code d'une ligne : `lineDetails` (`shopping_list.dart`).
- Toute entrée en stock (`StockRepository._bought`, peinture ou consommable par son nom, `addConsumablePots`)
  efface les marques de l'article. Codes sans peinture regroupés par maquette.
- Palette, « Lancer la maquette », établi et étape ne font plus qu'y renvoyer (`openShoppingList`).
- Style « Nuancier » ; un commandé est en `StatusTone.ordered`, un équivalent porte l'étiquette « équivalent ».
- `shopping_list.dart` (`byBrand` avec « Consommables », `alternativesFor`, `shoppingDocument`) : export par
  `core/export/` (8.4), **seulement les articles à acheter**, jamais les commandés.
- Règles détaillées : `docs/decisions.md` (« Peintures et achats »).

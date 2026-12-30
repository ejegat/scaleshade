# needs/ — besoins par maquette (brique 8.2)

- Onglet « 8 Besoins » (`PrepStep.needs`, hors décompte de la préparation), `needs_screen.dart`.
- `kit_needs.dart` : `kitNeeds` / `kitNeedsProvider` (`KitNeeds` : `fromManual` = peintures de `resolveScheme`
  regroupées par peinture choisie ou proposée, avec couleurs et nombre de pièces posées ; `added` = ajoutés à la
  main hors palette ; `mixes` = mélanges et couches (`+`, ` puis `, codes en majuscules) ; `unlinked` = codes sans
  peinture) ; `supplies` (10d-1) = vernis brillant, vernis mat, assouplissant tant qu'il reste un décalque à poser, vernis mat
  jusqu'à la fin de l'étape (`decalSuppliesNeeded`, schéma actif, hors repères reliés) (`NeedLine.kind`, couvert par `supplyOf`), `missingSupplies`). `NeedLine.toBuy` = pas de pot.
- `KitExtraNeeds` (peinture ou libellé, note) par `NeedsRepository` ; un ajout sur une peinture de la palette
  rejoint sa ligne (choix d'Eric, 08/12/2026) ; un consommable se rapproche du stock par son nom (`searchKey`).
- `add_need_dialog.dart` : deux colonnes (recherche à gauche, sorte et note à droite) pour garder les résultats
  au-dessus du clavier.

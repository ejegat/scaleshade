# kits/ — maquettes et préparation

- `KitBrands` : renommer une marque met à jour `Kits.manufacturer` ; alerte doublon sur la référence.
- `preparation.dart` : `PrepStep` (7 onglets, plus « 8 Besoins » hors décompte) et `preparationProvider`
  (✓ calculés : pages, tableau sans ligne à vérifier, pièces déclarées, étapes sans zone proposée, poses).
- Onglets et barre « Préparer » / « Prochaine étape » avec « Lancer la maquette » : `manual/kit_header.dart`.
- `launch_dialog.dart` (« Lancer la maquette ») : couleurs manquantes du schéma actif via `resolveScheme`, envoi en
  liste d'achats sans bloquer, passage en cours.
- `kits_screen.dart` sert deux entrées du rail (lot 9) : `KitsScope.started` (« En cours » : préparation et en
  cours, terminées en onglet) et `KitsScope.stash` (« Réserve » : `notStarted`, seul écran avec « + Maquette »).
- `KitStatus` est stocké par son nom (ajouter une valeur ne demande pas de migration).
- Fiche maquette (`kit_form_screen.dart`, en modification) : `kit_decals_section.dart` (`KitDecalsSection` :
  planches de la maquette, « Retirer », « Ajouter une planche » du stock ou nouvelle, besoins des décalques ;
  brique 10d-2). `deleteKit` rend les planches du commerce au stock.
- Variantes (brique 9) : `KitSchemesSection` (`variants/kit_schemes_section.dart`) dans la fiche ; menu « tous schémas » / variante
  par planche du commerce (`VariantRepository.keepSheetFor`).

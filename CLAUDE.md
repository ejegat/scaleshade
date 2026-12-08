# ScaleShade — contexte projet pour Claude Code

Appli Flutter de suivi de maquettes pour Eric : notice annotée, plan de peinture par étape, stock de peintures,
correspondances de teintes entre marques. Lire avant toute fonctionnalité ou écran :

| Document | Contenu |
| --- | --- |
| `docs/specs.md` | specs fonctionnelles (copie de travail, plus à jour que la doc claude.ai ; en cas d'écart, demander à Eric) |
| `docs/screens.md`, `docs/screens/` | écrans validés : charte, contenu, enchaînements |
| `docs/specs_lecture_auto.md` | brique 7 révisée (06/12/2026) : notice en saisie guidée, déclaration des pièces, pose guidée, export et détecteur |
| `docs/specs_variantes.md` | brique 9 : variantes de schéma ; à lire aussi avant la brique 8 (`resolveScheme`) |

Hors dépôt : doc de specs https://claude.ai/artifact/V2iVy5PWY6XBRANjVxypgG ; maquettes des écrans
https://claude.ai/artifact/RBaZzHFuAkn8PK4M6uu3Dt ; projet claude.ai « Application Gestion Maquette » (copies des
specs 7 et 9, `specs/SOURCES_catalogue_peintures.md`).

## Cible et environnement

- Tablette Android avec stylet, en **paysage**. Le téléphone ne reçoit qu'un fichier (PDF ou Markdown) de la liste
  d'achats. Windows prévu plus tard (Visual Studio pas installé).
- Identifiant `fr.gaelic.scaleshade` ; Flutter 3.50.1 / Dart 3.14 dans `C:\Users\jegat\Documents\dev\flutter` ;
  VS Code uniquement ; NDK 28.2 requis (SQLite compilé pour Android).
- **Hors connexion, sans IA ni service en ligne**, sans compte ni cloud en V1. Exception : ML Kit (reconnaissance
  de texte, modèle embarqué non génératif, sur l'appareil ; désactivé sous Windows).
- **Ne jamais lancer `flutter install`** : il désinstalle l'appli et efface les données d'Eric. Utiliser
  `flutter run`, ou `flutter build apk --debug` puis `adb install -r`.

## Façon de travailler

- Code, identifiants, commentaires et commits **en anglais** ; textes de l'interface et échanges avec Eric en français.
- `dart format .` et `flutter analyze` sans avertissement avant de rendre la main.
- Dépendances au minimum : toute nouvelle dépendance est proposée à Eric avec une phrase de justification.
- Eric débute en Flutter : expliquer les choix importants simplement.
- Petites briques : chacune se lance sur la tablette, se termine par un commit et un court récapitulatif en
  français de ce qu'Eric peut tester. Ne pas commencer la suivante sans son accord.

## Modèle de données

| Objet (FR) | Classe | Contenu principal | Liens |
| --- | --- | --- | --- |
| Marque | `Brand` | nom | → peintures |
| Peinture (catalogue) | `Paint` | gamme, code, nom, teinte | une marque |
| Correspondance | `PaintMatch` | confiance (exacte / proche / approchante), source (fabricant / communauté / perso) | deux peintures |
| Stock | `StockItem` | pots fermés et ouverts (`closedCount`, `openedCount`), libellé si consommable | une peinture ou rien |
| Marque d'achat | `PurchaseMark` | commandé (`orderedAt`, à la place de `insteadOfPaintId`), article libre (`addedByHand`), note | une peinture ou un libellé |
| Maquette | `Kit` | nom, marque, référence, échelle, statut, numérotation des pièces (`partNumbering`) | pages, étapes, grappes, pièces, pastilles |
| Page de notice | `ManualPage` | numéro, image, calque d'annotations | une maquette |
| Étape | `BuildStep` | numéro, terminée | zones `StepZones` (une par page) |
| Grappe | `Sprue` | nom (lettre ou nom libre), nb de pièces, exemplaires, ordre | une maquette |
| Pièce | `Part` | numéro, grappe (ou aucune), nom affiché (`B12`, `26`), inutilisée | une maquette |
| Pastille | `PaletteSwatch` | numéro, code de la notice, schéma | une maquette, une peinture |
| Pose | `Placement` | position du repère de la pièce sur la page | une étape, une page, une pièce |
| Couleur de pose | `PlacementColour` | **peinte oui/non** | une pose, une pastille (une pose peut n'en avoir aucune) |
| Marque de couleur | `ColourMark` | boîte du repère couleur imprimé | une étape, une page, une pastille |

Règles clés :
- Catalogue séparé du stock (l'appli connaît des peintures non possédées, pour proposer des équivalents).
- Le stock garde **une entrée par article** (peinture ou consommable) avec le nombre de pots, en sous-total
  fermés et ouverts (Eric, 06/12/2026). À 0 pot la ligne reste (« vide »). Besoins et liste d'achats se
  calculent (brique 8).
- « Peinte » est porté par chaque couleur de pose ; une pièce est peinte quand toutes ses couleurs le sont.
- Couleurs d'une étape = couleurs de ses poses + pastilles de ses marques de couleur (une marque n'a rien à cocher).
- Alertes, vue par couleur, pièces peintes et bilan sont **calculés** à partir des poses et du stock.

## Décisions prises (ne pas rediscuter sans Eric)

**Peintures et achats**
- Marques du catalogue : Vallejo, Tamiya, Humbrol, Mr. Color (marque « Mr. Hobby », codes `C28`). Revell viendra
  avec la **reconstruction du catalogue** après la brique 7 ; d'ici là une pastille Revell garde son code sans
  peinture liée, et un code Revell (nombre seul) n'est jamais lié à une autre marque.
- Correspondances : tables des fabricants + tableaux de la communauté, **sans** références pivot (FS/RAL/RLM).
  En V1 pour l'instant : correspondances perso + « teintes voisines en stock » (aperçu indicatif). Source et
  format d'import des tables : chantier à part, non décidé. Les équivalences citées dans les specs sont illustratives.
- Entrée en stock : un écran par ajout (nombre de pots fermés et ouverts, ou un consommable nommé), « Suivant »
  et « Terminé ». Écran Stock : − / + pour les fermés et les ouverts, total. Ouverture d'un pot toujours
  manuelle : « Pot ouvert » = un fermé devient ouvert ; « Pot terminé » = un ouvert de moins (un fermé sinon).
- **Brique 8 refondue le 06/12/2026** (plan validé, sous-étapes 8.1 à 8.4) : plus de couleurs habituelles ni de
  « Racheter ? » ; **consommables dans la V1** (libellé libre). La liste d'achats n'est pas
  stockée : besoins (`resolveScheme` des maquettes en préparation ou en cours + besoins ajoutés à la main) moins
  le stock. Un article est à acheter s'il est requis et absent ou à 0 pot. Marques d'achat pour « Commandé » et les
  articles libres ; « Reçu » ajoute des pots fermés (nombre choisi). « Je ne trouve pas » → « Choisir » commande l'équivalent à la
  place ; à « Reçu », il devient la peinture choisie des pastilles. Mélanges jamais comptés manquants.
- Liste d'achats partagée par le menu Android (PDF/Markdown), équivalents écrits sous chaque ligne ; « Je ne
  trouve pas » sur la tablette. Équivalents = correspondances perso, puis teintes voisines du catalogue dans
  les autres marques (« teinte voisine », indicatif).
- **Mélanges** (Revell J = 50 % 302 + 50 % 378) : une pastille, code « 302 + 378 (50/50) », sans peinture liée,
  sans lien avec le stock en V1. Deux couches : « 99 puis 731 ».

**Parcours de préparation** (détail : `docs/specs.md`, parcours 1)
- 4 statuts : pas commencée → **en préparation** → en cours → terminée.
- Ordre : notice → tableau des couleurs → pièces → étapes → pastilles et poses → palette et bilan →
  **« Lancer la maquette »**.
- Onglet **Pièces** (7c, remplace l'onglet Grappes et le plan des pièces) : par grappe (nom, nb de pièces,
  exemplaires → A1 à A30 créées) ou numéro simple (1 à N, Revell), choisi par maquette (`Kits.partNumbering`).
- « Lancer la maquette » : couleurs manquantes du schéma actif avec la première étape où elles servent, envoi en
  liste d'achats, **sans bloquer** ; passe la maquette en cours. La Reprise signale une couleur manquante pour
  l'étape en cours ou la suivante.
- Alerte « pièce non peinte » **en arrivant sur une étape** ; choix « elle est peinte » ou « à peindre ».

**Notice : saisie guidée** (brique 7 révisée le 06/12/2026, détail : `docs/specs_lecture_auto.md`)
- La pose automatique des couleurs près des pièces est **abandonnée** (moins de 10 % de détections justes). On
  garde la 7a (numéros d'étape, zones proposées) et la 7b (tableau des couleurs → pastilles). L'ancienne 7c
  (lecture près des pièces, poses proposées) et le plan des pièces (zones de grappes, lecture des numéros) sont
  retirés de l'interface et du code (historique git) ; l'ancienne 7d (profils, calibrage) est abandonnée.
- Revell : couleur = **lettre** dans un drapeau ; tableau lettre → code (dernier nombre de la 1re ligne du
  bloc). Étapes : chiffre détouré dans un cadre.
- **7c** déclaration des pièces (onglet Pièces). **7d** pose guidée, écran Pastilles, en deux temps :
  7d-1 = nouveau modèle (une pose = une pièce dans une étape, plusieurs couleurs `PlacementColours` avec
  « peinte » par couleur, marques de couleur `ColourMarks`, `StepZones.isVerified`), migration des anciennes
  poses, établi adapté ; 7d-2 = outils Pastille et Pièce (pavé numérique), sélecteur de couleurs avec
  pré-sélection des marques proches, marque sans pièce « à vérifier », « Étape vérifiée ».
- Décisions du 06/12/2026 (plan validé) : les poses restent rattachées à `stepId` + `pageId` (pas à la zone,
  qui est recréée au recadrage) ; poses proposées non validées supprimées à la migration ; zones de grappes et
  page du plan supprimées ; Revell en numéro simple (Shelby : « 13 » au lieu de « B13 ») ; une étape sur deux
  pages se vérifie d'un seul bouton ; l'écran Repères (ancienne 7e) reste tel quel jusqu'à la nouvelle 7e.
- **Décalcomanies ignorées en V1**.
- **Pages vérifiées et export** : aujourd'hui écran Repères (depuis l'onglet Notice) + export `.zip` YOLO
  (`archive`, `share_plus`). Nouvelle 7e : une page est vérifiée quand toutes ses étapes le sont, boîtes tirées
  des zones, marques, poses et repères du tableau ; l'écran Repères ne servira plus qu'aux repères que la pose
  ne couvre pas.
- La brique 7 est terminée **avant** la brique 8 (8.1 déjà faite et validée).

**Variantes de schéma** (détail : `docs/specs_variantes.md`)
- Une variante n'enregistre que des **écarts** par rapport à l'original : **remplacer** une pastille ou
  **scinder** (dans la V1). 4 variantes au plus. Un seul **schéma actif** (`Kits.activeVariantId`, null =
  original) affiché partout, sans rappel de l'ancien code.
- Une seule fonction `resolveScheme(kitId, variantId?)` pour tout écran qui montre une couleur ; la brique 8
  l'utilise déjà (original seulement au début).
- À confirmer au début de la 9a : `baseScheme` (variante partant d'un schéma A/B/C), variante = couleur demandée,
  pastilles scindées numérotées 5a, 5b.

**Après la V1** : technique de peinture, peindre une pièce que la notice ne
peint pas, scan des codes-barres (pot et boîte ; `mobile_scanner` refusé pour l'instant).

**Design** : orange réservé aux actions et à la sélection ; cases « peinte » en vert ; pastilles posées décalées
avec un trait vers la pièce ; code à côté des pastilles.
Style de composants « Nuancier » (choisi par Eric le 07/12/2026) adopté pour **toute l'appli** ; **écran Stock = écran
de référence** (validé le 07/12/2026). Widgets de `lib/core/widgets` : `SwatchButton` (action principale : bloc encre +
bande orange), `UnderlineButton` (action secondaire soulignée), `NuancierCounter` (− valeur +), `FilterTabs` (choix
unique en onglets soulignés, petit titre gris par groupe), `StatusTag` (`.custom` pour un état hors stock : équivalent,
mon choix), `PaintCard` (`trailing`, `swatchIcon`, `dense`), `NuancierTile` (ligne blanche choisissable, cadre encre) ;
jetons `NuancierStyle` / `NuancierMetrics` (`lib/core/theme/nuancier_style.dart`). Règle : **une seule `SwatchButton` par
écran ou panneau**, le reste en `UnderlineButton`. Thème Material aligné (lot 0) : `FilledButton` en encre, angles 4 px
partout sauf les dialogues (16 px). Migration par lots (1 Catalogue et ajout au stock, 2 Maquettes, 3 Préparation,
4 Établi), apparence seulement, **terminée le 07/12/2026** (charte : `docs/screens.md`) ; une sélection se marque en
encre, plus en orange. Anciens widgets : `PillButton` (angles 4 px) reste pour les interrupteurs et choix
dans une ligne, remplacé ailleurs par `FilterTabs` ou `UnderlineButton` ; `SwatchDot` (pastille ronde numérotée) gardé ;
`StatusChip` (angles 4 px) gardé pour la confiance des correspondances ; `CountStepper` supprimé (8.3) ; `PaintTile`
supprimé (remplacé par `PaintCard` / `PaintChoiceCard`).

## Choix techniques

- SQLite via **drift** (`build_runner`), **Riverpod** (les providers se libèrent quand plus personne ne les
  écoute : les `watch` dans `build`). **Jamais `ref.read(p.future)` sur un `StreamProvider` que l'écran n'écoute
  pas** : l'attente ne finit jamais, sans erreur (bouton « qui ne fait rien »). Lire le dépôt (`watch…(id).first`).
- Packages validés : `image_picker`, `path_provider`, `file_picker`, `pdfx`, `image`,
  `google_mlkit_text_recognition` (modèle latin embarqué, aucun téléchargement), `archive`, `share_plus` (7e-2),
  `pdf` (brique 8).
- Repérage des formes de la notice en Dart pur avec `image` (isolate), sans OpenCV.

## Plan V1 et état

| Brique | Contenu | État |
| --- | --- | --- |
| 0 | Socle : dossiers `lib/features/` et `lib/core/`, thème, paysage, rail de navigation, base drift | validée |
| 1 | Catalogue et stock (écrans 9, 10), gestion du catalogue | validée |
| 2 | Maquettes : liste, fiche (écran 1), stock de boîtes, doublon, marques de maquettes | validée |
| 3 | Notice : import photo/PDF, pages, annotation au stylet (écran 2) | validée |
| 4 | Découpage des étapes à la main (écran 2b) | validée |
| 5 | Palette, bilan, correspondances perso (écran 3) | validée |
| 6 | Établi : poses, reprise, arrivée, étape en cours, pièces peintes (écrans 4 à 8) | validée |
| 7a | ML Kit, numéros d'étape → zones proposées, photos de biais ; étapes Revell en cadres | validée |
| 7b | Tableau des couleurs Platz / Tamiya, puis Revell (drapeaux, repère ≠ code, mélanges) | validée |
| Parcours | Statut en préparation, onglets dans l'ordre + « Prochaine étape » | validé |
| 7c | Déclaration des pièces : onglet Pièces, par grappe ou numéro simple ; retrait de la lecture près des pièces et du plan | validée |
| 7d | Pose guidée : 7d-1 modèle des poses à plusieurs couleurs, 7d-2 outils Pastille et Pièce | validée (ergonomie à revoir plus tard) |
| 7e | Pages vérifiées et export YOLO ; adapté à la saisie guidée (boîtes tirées de la saisie, repère de pièce trouvé à la pose) | validée |
| 8 | Achats refondus : 8.1 stock (pots fermés / ouverts) et consommables, 8.2 besoins, 8.3 liste calculée, 8.4 export | 8.1 et 8.2 validées, 8.3 faite |
| 9 | Variantes de schéma (9a, 9b, 9c) | à faire |

## Reste à faire (dans l'ordre convenu)

Ordre décidé avec Eric le 06/12/2026 (brique 7 révisée) :

1. **7c** déclaration des pièces (validée le 06/12/2026).
2. **7d** pose guidée : 7d-1 puis 7d-2 (validée le 08/12/2026 ; Eric trouve l'ergonomie « un peu bizarre », gardée pour
   l'instant, à revoir plus tard). Retour d'Eric (06/12/2026) : les pastilles posées masquent trop la
   page scannée et l'empêchent de repérer toutes les couleurs ; à régler dans la 7d (pastilles plus petites ou
   translucides, masquables). `placement_screen` et ses dialogues passent au style « Nuancier » après la 7d-2
   (hors migration par lots).
3. **7e** export d'entraînement adapté aux saisies : validée le 08/12/2026.
4. **Brique 8** achats (prompt séparé d'Eric ; 8.1 stock validée) : 8.2 onglet Besoins
   (`KitExtraNeeds`, validée le 08/12/2026), 8.3 liste calculée (`PurchaseMarks`, `ShoppingItems` supprimée ; faite le 08/12/2026, à valider), 8.4 export
   générique.
5. **Brique 9** : variantes (9a, 9b, 9c).
6. **Détecteur de repères** (§7 de la spec) dès 10 à 20 notices vérifiées : il **propose** marques et pièces
   dans l'écran de pose.
7. **Reconstruction du catalogue** avec Revell Email Color (quand Eric le décide).

Notices de test : Platz (cas n° 1) ; Revell 07242 Shelby GT 350 H (11 pages ; tableau page 4, plan page 5, étapes
pages 6 à 10).

## Repères techniques

**Base**
- Après une modification de `lib/core/database/tables.dart` : `dart run build_runner build`, monter
  `schemaVersion` (25 aujourd'hui) avec une migration ; `app_database.g.dart` est commité. Les clés étrangères sont
  coupées pendant `onUpgrade`. Tester une migration sur une copie de la vraie base avant la tablette
  (`test/migration_test.dart`).
- `KitStatus` est stocké par son nom (ajouter une valeur ne demande pas de migration).
- Catalogue de départ : `lib/core/database/starter_catalog.dart`. Ajouter une marque à une base existante :
  migration avec `seedStarterCatalog(this, brands: {...})` (exemple : 8 → 9 pour Mr. Color).
- Conflit de noms : la classe drift `Paint` masque celle de Flutter ; importer `app_database.dart` avec `show`
  dans un fichier qui dessine.
- Positions sur une page (zones, poses, numéros lus) : fractions de la page entière (0 à 1).

**Fichiers**
- Photos par `PhotoStore` (`lib/core/files/photo_store.dart`), chemin relatif en base ; supprimer le fichier
  avec sa fiche. Pages de notice dans `manual_pages/kit_<id>/`, JPEG, côté max 2400 px.
- Polices embarquées dans `assets/fonts` ; sources de l'icône dans `assets/icon/` (non embarquées).

**Par fonctionnalité** (`lib/features/`)
- `kits/` : `KitBrands` (renommer une marque met à jour `Kits.manufacturer`), alerte doublon sur la référence.
  `preparation.dart` : `PrepStep` (7 onglets) et `preparationProvider` (✓ calculés : pages, tableau sans ligne à
  vérifier, pièces déclarées, étapes sans zone proposée, poses). `manual/kit_header.dart` : onglets, barre « Préparer »
  ou « Prochaine étape » avec « Lancer la maquette ».
- `palette/scheme.dart` : `resolveScheme` (original seulement avant la brique 9 : schéma de la maquette + pastilles
  communes, triées) et `resolvedSchemeProvider` (null tant qu'il charge). Palette, « Lancer la maquette »
  (`kits/launch_dialog.dart`), Reprise (couleurs manquantes de l'étape en cours et de la suivante) passent par lui.
- `needs/` (8.2) : onglet « 8 Besoins » (`PrepStep.needs`, hors décompte de la préparation), `needs_screen.dart`.
  `kit_needs.dart` : `kitNeeds` / `kitNeedsProvider` (`KitNeeds` : `fromManual` = peintures de `resolveScheme`
  regroupées par peinture choisie ou proposée, avec couleurs et nombre de pièces posées ; `added` = ajoutés à la
  main hors palette ; `mixes` = mélanges et couches (`+`, ` puis `, codes en majuscules) ; `unlinked` = codes sans
  peinture). `NeedLine.toBuy` = pas de pot. `KitExtraNeeds` (peinture ou libellé, note) par `NeedsRepository` ; un
  ajout sur une peinture de la palette rejoint sa ligne (choix d'Eric, 08/12/2026) ; un consommable se rapproche du
  stock par son nom (`searchKey`). `add_need_dialog.dart` : deux colonnes (recherche à gauche, sorte et note à
  droite) pour garder les résultats au-dessus du clavier.
- `stock/` : `StockRepository` (`addPaintPots`, `addConsumable`, `setCounts`, `openPot` → `OpenPotResult`,
  `finishPot`, `remove`/`restore`, `isNeededByActiveKit`), `StockLine` (peinture ou consommable) ;
  `pot_count.dart` (`total`, `hasPot` = au moins un pot, `stockText` : « 3 pots dont 1 ouvert », « vide »).
  Migrations : 17 → 19 garde les nombres (fermés = pots − ouverts) ; 18 (un état, livrée un soir) → 19 : un pot
  par état, vide = 0.
- `shopping/` (8.3) : liste **calculée** par `purchase_list.dart` (`purchaseList`, `purchaseListProvider`) : besoins
  (`kitNeedsProvider`) des maquettes en préparation ou en cours (`isActiveKit`) sans pot, une ligne par article
  (`PurchaseLine`, clé `articleKey` : `p:id` ou `c:` + `searchKey`, `uses` par maquette), plus les `PurchaseMarks`
  (`purchase_repository.dart`) : `addFree` (article libre, `addedByHand`), `order` (`orderedAt`), `orderInstead`
  (« Je ne trouve pas » → « Choisir » : `insteadOfPaintId`, la ligne demandée passe dans la commande),
  `cancelOrder` (un article libre revient à acheter), `receive` (pots fermés ; l'équivalent devient la peinture
  choisie des pastilles `swatchesToSwitch`). Toute entrée en stock (`StockRepository._bought`, peinture ou
  consommable par son nom, `addConsumablePots`) efface les marques de l'article. Codes sans peinture regroupés par
  maquette. Palette, « Lancer la maquette », Reprise et étape ne font plus qu'y renvoyer (`openShoppingList`).
  `shopping_screen.dart` en style « Nuancier » (`StatusTone.ordered`). `shopping_list.dart` (`byBrand` avec
  « Consommables », `alternativesFor`, Markdown), `shopping_pdf.dart` (page de téléphone, police Inter) : export
  provisoire jusqu'à la 8.4.
  Module réutilisable `core/export/` : `markdown.dart` (`markdownTable`), `share_file.dart` (`shareFile`).
- `catalog/` : `CatalogRepository`, `match_repository.dart` (`MatchIndex`, deux sens), `paint_tile.dart`.
  Recherche : `lib/core/utils/text_search.dart` (ignore casse, accents, tirets, points).
- `manual/` : calque d'annotations JSON (`annotations.dart`) ; le stylet dessine, le doigt zoome. Photo de biais :
  `crop_screen.dart`, `page_images.dart` (`findSheetCorners`, `rectifyPage`).
- `steps/` : numéros toujours continus, une zone par page et par étape ; supprimer ou recadrer une page efface
  ses zones. `zone_editor.dart` est générique (`EditorZone`, `EditorMark`), partagé avec l'écran Repères.
- `placements/` (7d-1) : `PlacementRepository`. Une pose = une pièce dans une étape, sur une page ; une seule par
  (étape, page, pièce) : `addPlacement` crée la pièce tapée si elle n'est pas déclarée et ajoute la couleur à la
  pose existante ; `addColour`, `setColours` (garde « peinte » des couleurs gardées), `changePart` (fusionne avec
  la pose de l'autre pièce), `changeColour`, `setPainted` (ids des **couleurs**), `movePlacement`,
  `removeColour` (la pose part avec sa dernière couleur), `deletePlacement`, `addColourMark`/`deleteColourMark` ;
  une pièce reste déclarée sans pose. `placedPartsProvider` (`PlacedPart` : pose + couleurs),
  `placementsProvider` (`PlacedSwatch` : une entrée par couleur, ce que l'établi compte), `colourMarksProvider`,
  `placedPartsOf` ; `StepRepository.setStepVerified` (toutes les zones de l'étape ; couper ou fusionner une
  étape la remet à vérifier). Migration 20 → 21 : couleurs d'une même pièce fusionnées sur la 1re pose, doublon
  de couleur peint seulement si tous l'étaient, couleur sans pièce → marque de couleur. `step_page_view.dart` :
  une ancre par pose, ses pastilles côte à côte puis le nom de la pièce ; `compact` (60 %, demi-transparent) et
  `showOverlays` pour l'écran Pastilles ; marques en cadre fin à la couleur (jamais d'aplat) avec leur numéro.
  7d-2 : écran Pastilles `placement_screen.dart` en saisie guidée (outils Pastille et Pièce, liste de l'étape,
  « Étape vérifiée » passe à la suivante, « Reprendre l'étape ») ; `part_keypad.dart` (`PartKeypad.applyKey`) ;
  `colour_selector_dialog.dart` (`showColourSelector` → `ColoursChosen` ou `PlacedActionChosen`) ;
  `guided_entry.dart` (`nearSwatches` à moins de `nearDistance` = 8 % de la largeur de page, `marksWithoutPart`,
  `markSizeFor` = taille mesurée dans le tableau des couleurs) ; `placePart`, `updateColourMark` ; `part_picker_dialog.dart` (grappes puis grille des pièces déclarées, ou référence
  tapée) ; écran Pastilles `placement_screen.dart` (bouton « Pièces » vers l'onglet). Grappes : `Sprues.name` =
  lettre imprimée (`isLetterSprue`, pièces `B12`) ou nom libre (« Roues 3 »).
- `parts/` (7c) : `PartsRepository` (`addSprue` crée les pièces 1 à N par grappe, `updateSprue` en ajoute ou
  retire celles sans couleur, `deleteSprue` supprime ses pièces et leurs poses, `setPlainCount`, `setNumbering`,
  `addPart`, `setUnused`, `deletePart`, `ensurePart` pour une pièce tapée à la pose), `spruesProvider`,
  `partsProvider` ; `parts_screen.dart` (onglet Pièces). Nom affiché stocké dans `Parts.reference`, unique par
  maquette, recalculé par `core/database/parts_upkeep.dart` (`partLabel`, `relabelParts`, `fillSprueParts`,
  `isLetterSprue`) ; en numéro simple, deux pièces de même numéro gardent leur nom de grappe.
- `palette/` : `manualPaintId` = peinture citée ; `paintId` = choix d'Eric, null = proposition automatique
  recalculée à chaque changement de stock (`palette_review.dart`). `Kits.scheme` ; pastille `scheme` null =
  commune. Numéros de pastilles continus.
- `workbench/painted_parts.dart` : peinte, bloquante, partielle, plus tard, sans couleur.
- `reading/` : analyse d'image en Dart pur dans un isolate (`page_analysis.dart`), lecture ML Kit sur une planche
  (`marker_reader.dart`). Résultats par page dans `PageReadings` (JSON fusionné par `savePageReading`,
  `reading/page_reading_store.dart` : étapes ; d'anciennes clés `codeMarks`, `planParts` restent sans lecteur,
  sauf `codeMarks`/`partLabels` encore repris par les propositions de l'écran Repères). Une zone ou une ligne proposée est « à vérifier » et devient celle
  d'Eric dès qu'il la touche ; une lecture ne remplace pas ce qu'Eric a fait.
  - Étapes : `step_detection.dart` (cases noires, Platz) ; `framed_steps.dart` (Revell : cadres = grandes zones de
    papier, numéro détouré rempli puis lu, numéro manquant déduit des voisins, doublon final mis de côté).
  - Tableau : `colour_table.dart` (Platz, Tamiya), `flag_table.dart` (Revell) ; `ColourTableRows.label` = repère
    imprimé, `code` = code catalogue ; `ColourCodeProfile.forKit` (marque inconnue = format demandé). Les petites
    cases sont agrandies avec seuil propre avant ML Kit.
- `markers/` (7e) : `training_boxes.dart` (`kitTraining`, `kitTrainingProvider`, `PageTraining`) tire les boîtes
  de la saisie : marques de couleur, repères des pièces posées (`Placements.label*`), numéros et cadres d'étape lus
  dans les zones d'Eric, lignes du tableau ; un doublon d'une boîte tracée (même sorte, recouvrement > 50 %) est
  écarté. Page **prête** = vérifiée à la main (`verifiedAt`) ou couverte par la saisie : des étapes, toutes
  vérifiées, chaque pièce posée avec sa boîte, chaque étape qui commence sur la page avec son numéro, tableau sans
  ligne à vérifier. Une page de tableau seul se vérifie à la main. L'écran Repères montre ces boîtes en trait plein
  (non modifiables) et ce qui manque ; `propose` ne propose plus ce que la saisie encadre. Repère de pièce :
  `placements/label_box.dart` (`findLabelBox`, Dart pur : caractères autour du point touché, case couleur pleine
  exclue et toucher sur une case → rien), lancé par `PlacementRepository.boxLabel` (isolate) à la pose et au
  déplacement ; les poses d'avant la 22 n'en ont pas (point sur la case couleur). Pièce imprimée deux fois dans
  une étape (A7 gauche et droite, choix A d'Eric le 08/12/2026) : une seule pose, plus un **autre repère**
  `PlacementLabels` (point + boîte) par impression ; outil Pièce touché loin des repères existants (> 3 % de la
  largeur) → `addLabel`, près → couleurs de la pose ; `PlacedPart.labels` ; `changePart` vers une pièce déjà posée
  lui donne les repères. `PageMarkers` (sorte `MarkerKind`, boîte en fractions, `isProposed`), `ManualPages.verifiedAt`.
  `proposedMarkers` tire les boîtes de la lecture enregistrée (`stepMarks`, `frames` si Revell, `codeMarks`,
  `partLabels`) ; `MarkerRepository.propose` seulement sur une page sans repère et non vérifiée ; `move`/`setKind`
  valident ; `setVerified` lève `ProposedMarkersLeft`. `markers_screen.dart` réutilise `ZoneEditor` (`minSide`,
  `maxZoom`, `zoneColor` : boîtes sans étiquette, couleur par sorte, tracées à l'extérieur avec un liseré blanc).
  `training_export.dart` (7e-2) : bouton « Exporter » de l'écran Repères, pages vérifiées de **toutes** les
  maquettes ; `.zip` Ultralytics (`data.yaml`, `images/`, `labels/` `classe cx cy l h`, `pages.csv` pour séparer
  les notices entre entraînement et validation sur le PC), classe = `MarkerKind.index` ; écrit dans un isolate
  (`archive`), partagé par `share_plus`.

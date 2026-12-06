# ScaleShade — contexte projet pour Claude Code

Appli Flutter de suivi de maquettes pour Eric : notice annotée, plan de peinture par étape, stock de peintures,
correspondances de teintes entre marques. Lire avant toute fonctionnalité ou écran :

| Document | Contenu |
| --- | --- |
| `docs/specs.md` | specs fonctionnelles (copie de travail, plus à jour que la doc claude.ai ; en cas d'écart, demander à Eric) |
| `docs/screens.md`, `docs/screens/` | écrans validés : charte, contenu, enchaînements |
| `docs/specs_lecture_auto.md` | brique 7 : lecture automatique, profils de notice, cas Platz et Revell, 7e et détecteur (§7.1) |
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
| Ligne d'achat | `ShoppingItem` | nb de pots, origine (bilan / racheter / manuel) | une peinture |
| Maquette | `Kit` | nom, marque, référence, échelle, statut, page du plan | pages, étapes, grappes, pièces, pastilles |
| Page de notice | `ManualPage` | numéro, image, calque d'annotations | une maquette |
| Étape | `BuildStep` | numéro, terminée | zones `StepZones` (une par page) |
| Grappe | `Sprue` | nom (lettre ou nom libre), nb de pièces, exemplaires, zone sur le plan | une maquette |
| Pièce | `Part` | référence (`B12` ou `26`), grappe (peut être inconnue), inutilisée, issue du plan | une maquette |
| Pastille | `PaletteSwatch` | numéro, code de la notice, schéma | une maquette, une peinture |
| Pose | `Placement` | position sur la page, **peinte oui/non** | une étape, une pièce, une pastille |

Règles clés :
- Catalogue séparé du stock (l'appli connaît des peintures non possédées, pour proposer des équivalents).
- Le stock garde **une entrée par article** (peinture ou consommable) avec le nombre de pots, en sous-total
  fermés et ouverts (Eric, 06/12/2026). À 0 pot la ligne reste (« vide »). Besoins et liste d'achats se
  calculent (brique 8).
- « Peinte » est porté par chaque pose ; une pièce est peinte quand toutes ses poses le sont.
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
- Ordre : notice → tableau des couleurs → grappes → étapes → pastilles et poses → palette et bilan →
  **« Lancer la maquette »**.
- Étape **Grappes** pour toutes les marques ; grappes tracées à la main sur le plan des pièces (pas de détection).
- « Lancer la maquette » : couleurs manquantes du schéma actif avec la première étape où elles servent, envoi en
  liste d'achats, **sans bloquer** ; passe la maquette en cours. La Reprise signale une couleur manquante pour
  l'étape en cours ou la suivante.
- Alerte « pièce non peinte » **en arrivant sur une étape** ; choix « elle est peinte » ou « à peindre ».

**Lecture automatique** (détail : `docs/specs_lecture_auto.md`)
- Dès la V1, sur l'appareil, toujours corrigeable à la main. Le tableau des couleurs validé est la référence :
  la lecture près des pièces ne cherche que ses repères.
- ML Kit ne se ré-entraîne pas : on enrichit la lecture par les **profils de notice**. Un détecteur YOLO
  entraînable est prévu **après** la brique 7 (§7.1), préparé par l'export des pages vérifiées (7e).
- Numérotation des pièces : `lettered` (Platz, Tamiya : `B28`) ou `sequential` (Revell : `26`, unique dans la
  maquette ; une pièce sans grappe n'y est pas « à vérifier »).
- Revell : couleur = **lettre** dans un drapeau (case + chevron) qui vise le dessin ; tableau lettre → code
  (dernier nombre de la 1re ligne du bloc). Pièces : cercle = plastique, triangle = chromée, carré =
  transparente. Grand nombre gras sans cadre = sous-ensemble. Étapes : chiffre détouré dans un cadre. Plan des
  pièces : numéros = pièces existantes, fond gris = pièce inutilisée.
- **Poses proposées** (7c-2) : de vraies poses marquées « proposée » (bleues), visibles **seulement sur l'écran
  Pastilles** ; ni Établi, ni Pièces peintes, ni alerte, ni ✓ de l'onglet tant qu'Eric ne les a pas validées.
  Confiance à deux niveaux : incertaine (entourée d'orange) sans pièce, pièce aussi proche qu'une autre, pièce
  inutilisée ou absente du plan. « Tout valider » ne valide que les sûres. Déplacer ou changer une proposition la
  valide. Relire ne remplace que les propositions non touchées et ne recrée pas une pose déjà faite.
- **Couleur sans pièce** : posée à l'endroit de la case ; « Choisir la pièce » ou « Valider sans pièce ». Validée,
  elle a sa ligne dans l'étape et le groupe « Sans pièce » de Pièces peintes.
- **Décalcomanies ignorées en V1** : leurs repères servent seulement à être écartés.
- **Pages vérifiées** (7e) : 7e-1 = écran Repères (depuis l'onglet Notice) + « page entièrement vérifiée » ;
  7e-2 = export `.zip` YOLO et partage (`archive`, `share_plus` acceptés). 7 sortes de repères (numéro d'étape,
  cadre d'étape, repère de pièce, case couleur, pointe de drapeau, décalcomanie, sous-ensemble). Boîtes
  préremplies par la lecture (proposées, en pointillé), validées une à une ou toutes ; une page ne se marque
  vérifiée qu'une fois sans proposition. Seules les pages vérifiées s'exportent, jamais une boîte proposée.
- La brique 7 est terminée **avant** la brique 8.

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
| Parcours | Statut en préparation, onglets dans l'ordre + « Prochaine étape », écran Grappes, lecture du plan des pièces | validé (lecture du plan imparfaite, acceptée) |
| 7c | Codes près des pièces (Platz) : lecture, poses proposées à vérifier ; lecture faible, à reprendre avec le détecteur | close |
| 7e | Pages vérifiées (écran Repères) et export YOLO | validée |
| 7d | Profils de notice (allégée, après le détecteur) | à faire |
| 8 | Achats refondus : 8.1 stock (pots fermés / ouverts) et consommables, 8.2 besoins, 8.3 liste calculée, 8.4 export | **8.1 à valider** |
| 9 | Variantes de schéma (9a, 9b, 9c) | à faire |

## Reste à faire (dans l'ordre convenu)

Décidé avec Eric le 06/12/2026 : la lecture à règles près des pièces donne de mauvais résultats ; on arrête de
la régler et on revoit le repérage avec le détecteur entraînable (§7.1), après avoir accumulé des pages vérifiées.

1. ~~7e~~ : validée le 06/12/2026 (écran Repères, export `.zip` YOLO).
2. **Brique 8 refondue** (en cours, plan dans `docs/specs.md` parcours 3 et 4) : 8.1 stock (pots fermés /
   ouverts) et consommables (fait, à valider) ; 8.2 onglet Besoins (`KitExtraNeeds`) ; 8.3 liste calculée (`PurchaseMarks`,
   suppression de `ShoppingItems`, Commandé / Reçu, filtre par maquette, « Lancer la maquette » et Reprise
   adaptés) ; 8.4 export générique (Markdown, PDF) réutilisable en 9c.
3. **Détecteur de repères** (§7.1) quand assez de pages vérifiées (10 à 20 notices) : entraînement sur le PC,
   intégration derrière l'interface du repérage, comparaison avec les règles (gardées en repli). Remplace les
   anciens chantiers « 7c pour Revell » (repères `sequential`, drapeaux) et la partie « formes » de la 7d.
4. **7d allégée** : profils de notice (`ManualProfiles` : numérotation des pièces, `28B`, numérotation par
   grappe, tableau, plan des pièces), à revoir une fois le détecteur en place.
5. **Reconstruction du catalogue** avec Revell Email Color.
6. **Brique 9** : variantes (9a, 9b, 9c).

Faits et validés, limites connues : lecture du plan des pièces (pas d'ajout à la main d'un numéro manqué, grille
d'une grappe à lettre sans pièces inutilisées grisées) ; 7c-2 (poses proposées, Platz seulement, lecture faible).

Notices de test : Platz (cas n° 1) ; Revell 07242 Shelby GT 350 H (11 pages ; tableau page 4, plan page 5, étapes
pages 6 à 10).

## Repères techniques

**Base**
- Après une modification de `lib/core/database/tables.dart` : `dart run build_runner build`, monter
  `schemaVersion` (19 aujourd'hui) avec une migration ; `app_database.g.dart` est commité. Les clés étrangères sont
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
  vérifier, grappes, étapes sans zone proposée, poses). `manual/kit_header.dart` : onglets, barre « Préparer »
  ou « Prochaine étape » avec « Lancer la maquette ».
- `palette/scheme.dart` : `resolveScheme` (original seulement avant la brique 9 : schéma de la maquette + pastilles
  communes, triées) et `resolvedSchemeProvider` (null tant qu'il charge). Palette, « Lancer la maquette »
  (`kits/launch_dialog.dart`), Reprise (couleurs manquantes de l'étape en cours et de la suivante) passent par lui.
- `stock/` : `StockRepository` (`addPaintPots`, `addConsumable`, `setCounts`, `openPot` → `OpenPotResult`,
  `finishPot`, `remove`/`restore`, `isNeededByActiveKit`), `StockLine` (peinture ou consommable) ;
  `pot_count.dart` (`total`, `hasPot` = au moins un pot, `stockText` : « 3 pots dont 1 ouvert », « vide »).
  Migrations : 17 → 19 garde les nombres (fermés = pots − ouverts) ; 18 (un état, livrée un soir) → 19 : un pot
  par état, vide = 0.
- `shopping/` (à refaire en 8.3) : `ShoppingItems.kitId`, `replacesPaintId` ; `ShoppingRepository` ; une peinture
  remise en stock (fermé ou ouvert) retire sa ligne. `shopping_list.dart`
  (lignes, `byBrand`, `alternativesFor`, Markdown), `shopping_pdf.dart` (page de téléphone, police Inter).
  Module réutilisable `core/export/` : `markdown.dart` (`markdownTable`), `share_file.dart` (`shareFile`).
- `catalog/` : `CatalogRepository`, `match_repository.dart` (`MatchIndex`, deux sens), `paint_tile.dart`.
  Recherche : `lib/core/utils/text_search.dart` (ignore casse, accents, tirets, points).
- `manual/` : calque d'annotations JSON (`annotations.dart`) ; le stylet dessine, le doigt zoome. Photo de biais :
  `crop_screen.dart`, `page_images.dart` (`findSheetCorners`, `rectifyPage`).
- `steps/` : numéros toujours continus, une zone par page et par étape ; supprimer ou recadrer une page efface
  ses zones. `zone_editor.dart` est générique (`EditorZone`, `EditorMark`), partagé avec l'écran Grappes.
- `placements/` : grappes `Sprues.name` = lettre imprimée (`isLetterSprue`, pièces `B12`) ou nom libre (pièce =
  numéro) ; renommer ou supprimer une grappe à nom déplace ou détache ses pièces. Une pièce est créée à la première
  pose et supprimée quand plus utilisée, sauf `fromPlan`. `sprues_screen.dart` (onglet Grappes : page du plan
  `Kits.spruePlanPageId`, zones tracées) ; `sprues_dialog.dart` (fenêtre depuis Pastilles) ;
  `part_picker_dialog.dart` (grille des pièces). `plan_parts.dart` : pièces du plan, chacune dans la plus petite
  zone de grappe qui la contient, recalculées quand une zone change ; une pièce que le plan ne liste plus part,
  sauf si une couleur y est posée.
- `palette/` : `manualPaintId` = peinture citée ; `paintId` = choix d'Eric, null = proposition automatique
  recalculée à chaque changement de stock (`palette_review.dart`). `Kits.scheme` ; pastille `scheme` null =
  commune. Numéros de pastilles continus.
- `workbench/painted_parts.dart` : peinte, bloquante, partielle, plus tard, sans couleur.
- `reading/` : analyse d'image en Dart pur dans un isolate (`page_analysis.dart`), lecture ML Kit sur une planche
  (`marker_reader.dart`). Résultats par page dans `PageReadings` (JSON fusionné par `savePageReading` : étapes,
  `codeMarks`, `planParts`/`planValidated`). Une zone ou une ligne proposée est « à vérifier » et devient celle
  d'Eric dès qu'il la touche ; une lecture ne remplace pas ce qu'Eric a fait.
  - Étapes : `step_detection.dart` (cases noires, Platz) ; `framed_steps.dart` (Revell : cadres = grandes zones de
    papier, numéro détouré rempli puis lu, numéro manquant déduit des voisins, doublon final mis de côté).
  - Tableau : `colour_table.dart` (Platz, Tamiya), `flag_table.dart` (Revell) ; `ColourTableRows.label` = repère
    imprimé, `code` = code catalogue ; `ColourCodeProfile.forKit` (marque inconnue = format demandé). Les petites
    cases sont agrandies avec seuil propre avant ML Kit.
  - Codes près des pièces : `part_codes.dart` (`findCodeBoxes`, `partsNextTo` : la plus proche d'abord,
    `CodeMark.ambiguous` si une autre est presque aussi proche), `part_code_reading.dart` ; exige un tableau validé.
    Propositions : `placements/proposals.dart` (`proposalsFrom` : étape dont la zone contient la case, pastille du
    même code, point = centre de la case) puis `PlacementRepository.replaceProposals`. `Placements.partId`
    nullable, `isProposed`, `isUncertain` ; `placementsProvider` = poses d'Eric seulement,
    `placementsWithProposalsProvider` = avec les propositions (écran Pastilles, préparation).
    `PlacedSwatch.partLabel` = référence ou « sans pièce ».
  - Plan des pièces : `parts_plan.dart` (page puis 4 quarts agrandis ×2 ; fond gris = au moins 25 petits points
    d'encre pour 1000 px² autour du numéro, calibré sur la 07242), `parts_plan_reading.dart`.
- `markers/` (7e) : `PageMarkers` (sorte `MarkerKind`, boîte en fractions, `isProposed`), `ManualPages.verifiedAt`.
  `proposedMarkers` tire les boîtes de la lecture enregistrée (`stepMarks`, `frames` si Revell, `codeMarks`,
  `partLabels`) ; `MarkerRepository.propose` seulement sur une page sans repère et non vérifiée ; `move`/`setKind`
  valident ; `setVerified` lève `ProposedMarkersLeft`. `markers_screen.dart` réutilise `ZoneEditor` (`minSide`,
  `maxZoom`, `zoneColor` : boîtes sans étiquette, couleur par sorte, tracées à l'extérieur avec un liseré blanc).
  `training_export.dart` (7e-2) : bouton « Exporter » de l'écran Repères, pages vérifiées de **toutes** les
  maquettes ; `.zip` Ultralytics (`data.yaml`, `images/`, `labels/` `classe cx cy l h`, `pages.csv` pour séparer
  les notices entre entraînement et validation sur le PC), classe = `MarkerKind.index` ; écrit dans un isolate
  (`archive`), partagé par `share_plus`.

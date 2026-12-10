# ScaleShade — contexte projet pour Claude Code

Appli Flutter de suivi de maquettes pour Eric : notice annotée, plan de peinture par étape, stock de peintures,
correspondances de teintes entre marques.

## Où lire quoi

| Document | Contenu |
| --- | --- |
| `docs/specs.md` | specs fonctionnelles (copie de travail, plus à jour que la doc claude.ai ; en cas d'écart, demander à Eric) |
| `docs/screens.md`, `docs/screens/` | écrans validés : charte, contenu, enchaînements |
| `docs/specs_lecture_auto.md` | brique 7 : notice en saisie guidée, déclaration des pièces, pose guidée, notes, export et détecteur |
| `docs/specs_variantes.md` | brique 9 : variantes de schéma ; à lire aussi avant la brique 8 (`resolveScheme`) |
| `docs/ergonomie.md` | retouches d'ergonomie après la V1, en lots (un lot = une session) : lots livrés résumés, lots à faire détaillés ; maquettes dans `docs/screens/*_lot*.dc.html` |
| `docs/decisions.md` | décisions détaillées et datées (peintures et achats, préparation, notice, variantes, design, historique) |
| `lib/features/<f>/CLAUDE.md` | repères techniques de chaque fonctionnalité (chargés quand on travaille dans le dossier) |

Lire la spec et `docs/decisions.md` concernées avant toute fonctionnalité ou tout écran.

Hors dépôt : doc de specs https://claude.ai/artifact/V2iVy5PWY6XBRANjVxypgG ; maquettes des écrans
https://claude.ai/artifact/RBaZzHFuAkn8PK4M6uu3Dt et des retouches d'ergonomie
https://claude.ai/artifact/NZnAztg41jnfQzCivNxM1S ; projet claude.ai « Application Gestion Maquette » (copies des
specs 7 et 9 et de `docs/ergonomie.md`, `specs/SOURCES_catalogue_peintures.md`).

## Lecture du code (économie de contexte)

- Ne lire que le dossier de la fonctionnalité concernée (et son `CLAUDE.md`), plus `lib/core/` si besoin. Ne pas
  parcourir tout `lib/`.
- **Ne jamais lire ni modifier les fichiers générés** (`*.g.dart`, dont `app_database.g.dart` ≈ 665 Ko) : les
  régénérer. Pour une table, lire `lib/core/database/tables.dart`.
- Ne pas lire `build/`, `.dart_tool/`, `android/`, `windows/` sans besoin précis.
- Modifications ciblées : ne pas réécrire un fichier entier sans demande.

## Cible et environnement

- Tablette Android avec stylet, en **paysage**. Le téléphone ne reçoit qu'un fichier (PDF ou Markdown) de la liste
  d'achats. Windows prévu plus tard (Visual Studio pas installé).
- Identifiant `fr.gaelic.scaleshade` ; Flutter 3.50.1 / Dart 3.14 dans `C:\Users\jegat\Documents\dev\flutter` ;
  VS Code uniquement ; NDK 28.2 requis (SQLite compilé pour Android).
- **Hors connexion, sans IA ni service en ligne**, sans compte ni cloud en V1. Exception : ML Kit (reconnaissance
  de texte, modèle embarqué non génératif, sur l'appareil ; désactivé sous Windows).
- **Ne jamais lancer `flutter install`** : il désinstalle l'appli et efface les données d'Eric. Utiliser
  `flutter run`, ou `flutter build apk --debug` puis `adb install -r`.
- Version en bas du rail : `lib/core/app_info.dart` (`appBuild` + 1 à chaque lot livré, et `pubspec.yaml`) ; date
  du build par `--dart-define=BUILD_DATE="$(Get-Date -Format 'dd/MM HH:mm')"` (PowerShell) ou
  `--dart-define-from-file=.dart_tool/build_info.json` (écrit par la tâche VS Code « build date »).

## Façon de travailler

- Code, identifiants, commentaires et commits **en anglais** ; textes de l'interface et échanges avec Eric en français.
- Logique métier dans les repositories et providers, jamais dans les widgets.
- Avant de rendre la main : `dart format .`, `flutter analyze` sans avertissement, `flutter test`.
- Dépendances au minimum : toute nouvelle dépendance est proposée à Eric avec une phrase de justification.
- Eric débute en Flutter : expliquer les choix importants simplement.
- Petites briques : chacune se lance sur la tablette, se termine par un commit et un court récapitulatif en
  français de ce qu'Eric peut tester. Ne pas commencer la suivante sans son accord.
- Travail d'interface : suivre la charte « Nuancier » (ci-dessous, `docs/screens.md`, skill `scaleshade-design`).

## Stack réelle

- **drift** + `drift_flutter` (SQLite, `build_runner`) ; **`flutter_riverpod`** sans générateur (pas d'annotations
  `@riverpod`) ; lints `flutter_lints`. **Pas** de go_router (rail de navigation : `core/navigation/home_shell.dart`),
  ni freezed, ni l10n : les textes français sont dans le code.
- Dossiers : `lib/core/` (`database`, `export`, `files`, `navigation`, `theme`, `utils`, `widgets`) et
  `lib/features/<f>/` **à plat** (repository, écrans, dialogues dans le même dossier) : `catalog`, `kits`, `manual`,
  `markers`, `needs`, `palette`, `parts`, `placements`, `reading`, `shopping`, `steps`, `stock`, `workbench`.
- Riverpod : les providers se libèrent quand plus personne ne les écoute (les `watch` dans `build`). **Jamais
  `ref.read(p.future)` sur un `StreamProvider` que l'écran n'écoute pas** : l'attente ne finit jamais, sans erreur
  (bouton « qui ne fait rien »). Lire le dépôt (`watch…(id).first`).
- Packages validés : `image_picker`, `path_provider`, `file_picker`, `pdfx`, `image`,
  `google_mlkit_text_recognition` (modèle latin embarqué, aucun téléchargement), `archive`, `share_plus`, `pdf`.
- Repérage des formes de la notice en Dart pur avec `image` (isolate), sans OpenCV.

Commandes : `flutter pub get` ; `dart run build_runner build` ; `dart format .` ; `flutter analyze` ; `flutter test`.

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
| Étape | `BuildStep` | numéro, terminée, sous-ensemble à part (`startsSubassembly`) | zones `StepZones` (une par page) |
| Grappe | `Sprue` | nom (lettre ou nom libre), nb de pièces, exemplaires, ordre | une maquette |
| Pièce | `Part` | numéro, grappe (ou aucune), nom affiché (`B12`, `26`), inutilisée | une maquette |
| Pastille | `PaletteSwatch` | numéro, code de la notice, schéma | une maquette, une peinture |
| Pose | `Placement` | position du repère de la pièce sur la page | une étape, une page, une pièce |
| Couleur de pose | `PlacementColour` | **peinte oui/non**, peinte après l'étape (`paintAfterStepId`, vide = avant montage) | une pose, une pastille (une pose peut n'en avoir aucune) |
| Marque de couleur | `ColourMark` | boîte du repère couleur imprimé, `paintAfterStepId` | une étape, une page, une pastille |
| Renvoi d'étape | `StepLink` | boîte du renvoi imprimé (③ cerclé) ; l'étape reprend un sous-ensemble | une étape, l'étape reprise, une page |

Règles clés :
- Catalogue séparé du stock (l'appli connaît des peintures non possédées, pour proposer des équivalents).
- Le stock garde **une entrée par article** (peinture ou consommable) avec le nombre de pots, en sous-total
  fermés et ouverts. À 0 pot la ligne reste (« vide »). Besoins et liste d'achats se calculent (brique 8).
- « Peinte » est porté par chaque couleur de pose ; une pièce est peinte quand toutes ses couleurs le sont.
- Couleurs d'une étape = couleurs de ses poses + pastilles de ses marques de couleur (une marque n'a rien à cocher).
- Alertes, vue par couleur, pièces peintes et bilan sont **calculés** à partir des poses et du stock.
- Tout écran qui montre une couleur passe par `resolveScheme(kitId, variantId?)` (`palette/scheme.dart`).

## Base et fichiers (pièges transverses)

- Après une modification de `lib/core/database/tables.dart` : `dart run build_runner build`, monter
  `schemaVersion` (30 aujourd'hui) avec une migration ; `app_database.g.dart` est commité. Les clés étrangères sont
  coupées pendant `onUpgrade`. Tester une migration sur une copie de la vraie base avant la tablette
  (`test/migration_test.dart`).
- `KitStatus` est stocké par son nom (ajouter une valeur ne demande pas de migration).
- Catalogue : départ dans `lib/core/database/starter_catalog.dart` (Humbrol n'est que là), puis catalogue complet
  `assets/data/paints_catalog.json` (format `docs/catalogue.md`) importé par `catalog_import.dart`
  (`importCatalog`, ajoute sans rien modifier) à la création et à la migration 29. Les tests n'importent le
  fichier que s'ils passent `catalogJson` à `AppDatabase`. Nouveau fichier : migration qui relance l'import.
- Conflit de noms : la classe drift `Paint` masque celle de Flutter ; importer `app_database.dart` avec `show`
  dans un fichier qui dessine.
- Positions sur une page (zones, poses, numéros lus) : fractions de la page entière (0 à 1).
- Photos par `PhotoStore` (`lib/core/files/photo_store.dart`), chemin relatif en base ; supprimer le fichier
  avec sa fiche. Pages de notice dans `manual_pages/kit_<id>/`, JPEG, côté max 2400 px.
- Polices embarquées dans `assets/fonts` ; sources de l'icône dans `assets/icon/` (non embarquées).
- Export générique (8.4) `core/export/` : `export_document.dart` (`ExportDocument` → sections → `ExportItem` à cocher
  avec notes et pastille, `ExportTable`, `ExportParagraph` ; `exportMarkdown`, `exportPdf` page de téléphone
  390 × 844 en Inter, `shareDocument(doc, ExportFormat)`), `export_dialog.dart` (`showExportDialog` : PDF ou
  Markdown), `markdown.dart` (`markdownTable`), `share_file.dart`. La liste d'achats : `shoppingDocument`
  (`shopping_list.dart`, suit le filtre par maquette, seulement les articles à acheter) ; la 9c y passera un tableau.
  Recherche : `lib/core/utils/text_search.dart` (ignore casse, accents, tirets, points).

## Décisions en bref (détail et dates : `docs/decisions.md` ; ne pas rediscuter sans Eric)

- **Catalogue** : Vallejo, Tamiya, Mr. Hobby (codes `C28`), Revell Email Color (code = nombre seul, jamais lié à
  une autre marque) : 2 115 peintures importées (10/12/2026) ; Humbrol (catalogue de départ seul). Correspondances sans références pivot (FS/RAL/RLM) ; en V1 :
  perso + « teintes voisines » (indicatif).
- **Stock** : un écran par ajout (« Suivant » / « Terminé ») ; ouverture d'un pot toujours manuelle.
- **Achats (brique 8)** : liste **calculée, non stockée** = besoins (`resolveScheme` des maquettes en préparation ou
  en cours + besoins ajoutés à la main) − stock ; consommables dans la V1 ; mélanges jamais comptés manquants.
  Commandés dans un écran à part (« Commandé », sous Achats dans le rail, chiffre en attente), réception par ligne
  ou par commande ; l'export ne contient que les articles à acheter (lot 5 d'ergonomie).
- **Parcours** : pas commencée → en préparation → en cours → terminée ; onglets notice → tableau des couleurs →
  pièces → étapes → pastilles et poses → palette et bilan → « Lancer la maquette » (sans bloquer).
- **Notice** : saisie guidée ; la pose automatique des couleurs est abandonnée ; décalcomanies ignorées en V1.
- **Avant / après montage** (lot 6) : choix par couleur à la pose (« Avant » par défaut), report à une étape plus
  loin ; étape cible supprimée → étape de la pose ; établi en trois temps (avant / à assembler / après).
- **Sous-ensembles et planning** (lots 7 et 8 validés) : renvois d'étape saisis à la pose (outil « Étape ») ;
  l'arbre se déduit des renvois (une étape démarre à part quand celle d'avant est reprise plus loin ; case
  « Sous-ensemble à part » pour la Platz ; un sous-ensemble peut être repris plusieurs fois) ; onglet Planning de
  l'écran 8, ordre de montage personnel (`mountAfterStepId`), étapes validables dans le désordre avec garde-fou,
  « après montage » débloqué quand l'étape cible est terminée, séances par couleur (sans dates, une maquette à la
  fois).
- **Variantes** : écarts seulement (remplacer, scinder), 4 au plus, un seul schéma actif (`Kits.activeVariantId`).
- **Après la V1** : technique de peinture, peindre une pièce que la notice ne peint pas, scan des codes-barres.

## Design (charte « Nuancier », toute l'appli)

Orange réservé aux actions ; une sélection se marque en encre ; cases « peinte » en vert ; pastilles posées décalées
avec un trait vers la pièce, code à côté. **Écran Stock = référence.** Widgets de `lib/core/widgets` :
`SwatchButton` (action principale : bloc encre + bande orange — **une seule par écran ou panneau**),
`UnderlineButton` (action secondaire), `NuancierCounter` (− valeur +), `FilterTabs` (choix unique en onglets
soulignés), `StatusTag` (`.custom` pour un état hors stock), `PaintCard` (`trailing`, `swatchIcon`, `dense`),
`NuancierTile` (ligne choisissable, cadre encre), `LabeledSwitch` (interrupteur d'affichage avec libellé) ; jetons `NuancierStyle` / `NuancierMetrics`
(`lib/core/theme/nuancier_style.dart`). Thème : `FilledButton` en encre, angles 4 px sauf dialogues (16 px).
Anciens widgets : `PillButton` pour interrupteurs et choix dans une ligne seulement ; `SwatchDot` gardé ;
`StatusChip` pour la confiance des correspondances ; `CountStepper` et `PaintTile` supprimés.

## Plan V1 et état

| Brique | Contenu | État |
| --- | --- | --- |
| 0 à 6 | Socle, catalogue et stock, maquettes, notice, découpage, palette, établi | validées |
| 7a–7e | Lecture des étapes et du tableau, parcours, déclaration des pièces, pose guidée, export YOLO | validées (7d : ergonomie à revoir plus tard) |
| 8 | Achats : 8.1 stock et consommables, 8.2 besoins, 8.3 liste calculée, 8.4 export | validée (08/12/2026) |
| Ergonomie | lots 1 à 6 (bandeaux, Apprentissage, pastilles en zoom, notes à la pose, Commandé, avant / après montage) | livrés le 09/12/2026 |
| Ergonomie | lot 7 renvois d'étape et « Sous-ensemble à part » | validé le 10/12/2026 (build 7) |
| Ergonomie | lot 8 planning en arbre et séances par couleur (8a, 8b) | validé le 10/12/2026 (build 9) |
| Ergonomie | lot 9 rail regroupé par famille (En cours, Réserve ; Peintures) | validé le 10/12/2026 (build 12) |
| Ergonomie | lot 10 établi refondu : on entre par le planning | validé le 10/12/2026 (build 13) |
| Ergonomie | lot 11 étapes d'assemblage sans peinture, « Assemblage seul », « À monter sans attendre » | validé le 10/12/2026 (build 14) |
| Ergonomie | lot 12 étapes bloquées par une peinture à acheter, filtre « Bloquées » | validé le 10/12/2026 (build 15) |
| Catalogue | catalogue complet (2 115 peintures, Revell compris), migration 29 ; pastilles reliées, migration 30 | livré le 10/12/2026 (builds 10 et 11) |
| 9 | Variantes de schéma (9a, 9b, 9c) | à faire |

Suite, dans l'ordre convenu :
1. **Brique 9** : variantes (9a, 9b, 9c). À confirmer au début de la 9a : `baseScheme`, variante = couleur
   demandée, pastilles scindées numérotées 5a, 5b.
2. **Détecteur de repères** (§7 de `docs/specs_lecture_auto.md`) dès 10 à 20 notices vérifiées : il **propose**
   marques et pièces dans l'écran de pose.
3. Catalogue : table `paint_standard_refs` (champ `refs` du fichier), finitions Revell, quand Eric le décide.

En attente : ergonomie de la pose guidée (« un peu bizarre ») ; passage de `placement_screen` et de ses dialogues
au style « Nuancier ».

Notices de test : Platz (cas n° 1) ; Revell 07242 Shelby GT 350 H (11 pages ; tableau page 4, plan page 5, étapes
pages 6 à 10).

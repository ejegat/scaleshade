# ScaleShade — contexte projet pour Claude Code

Appli Flutter de suivi de maquettes pour Eric : notice annotée, plan de peinture par étape, stock de peintures,
correspondances de teintes entre marques.

## Où lire quoi

| Document | Contenu |
| --- | --- |
| `docs/specs.md` | specs fonctionnelles (copie de travail, plus à jour que la doc claude.ai ; en cas d'écart, demander à Eric) |
| `docs/screens.md`, `docs/screens/` | écrans validés : charte, contenu, enchaînements |
| `docs/specs_lecture_auto.md` | brique 7 : notice en saisie guidée, déclaration des pièces, pose guidée, notes, export et détecteur |
| `docs/specs_decalques.md` | brique 10 (faite avant la 9) : décalcomanies, planches, page de marquage final, séances vernis / décalques, besoins génériques |
| `docs/specs_variantes.md` | brique 9 : variantes de schéma (`resolveScheme`, répartition, notes, comparaison) ; écarts avec la spec : §10 |
| `docs/catalogue.md` | fichier du catalogue de peintures : format, conventions, script qui le reconstruit, import |
| `docs/ergonomie.md` | retouches d'ergonomie après la V1, en lots (un lot = une session) : lots livrés résumés, sujets à décider ; maquettes dans `docs/screens/*_lot*.dc.html` |
| `docs/specs_seances.md` | lot 17 : planning par séances (17a algo, 17b vue, 17c suggestions) |
| `docs/specs_sauvegarde.md` | lot 18 : sauvegarde (18a), restauration (18b), rappel et copie avant migration (18c) |
| `docs/decisions.md` | règles en vigueur par thème (peintures et achats, préparation, notice, établi et planning, variantes, design) |
| `lib/features/<f>/CLAUDE.md` | repères techniques de chaque fonctionnalité (chargés quand on travaille dans le dossier) |

Lire la spec et `docs/decisions.md` concernées avant toute fonctionnalité ou tout écran.

Hors dépôt : doc de specs https://claude.ai/artifact/V2iVy5PWY6XBRANjVxypgG ; maquettes des écrans
https://claude.ai/artifact/RBaZzHFuAkn8PK4M6uu3Dt et des retouches d'ergonomie
https://claude.ai/artifact/NZnAztg41jnfQzCivNxM1S ; projet claude.ai « Application Gestion Maquette » (copies des
specs 7 et 9, des décalques, des séances et de la sauvegarde, de `docs/ergonomie.md`, et
`specs/SOURCES_catalogue_peintures.md`).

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
- Identifiant `fr.gaelic.scaleshade` ; VS Code uniquement ; NDK 28.2 requis (SQLite compilé pour Android).
- Poste Linux : Flutter 3.50.3 / Dart 3.14.3 dans `/home/eric/dev/flutter`, SDK Android dans `/home/eric/Android/Sdk`
  (`platform-tools/adb`). Poste Windows : `C:\Users\jegat\Documents\dev\flutter`.
- **Hors connexion, sans IA ni service en ligne**, sans compte ni cloud en V1. Exception : ML Kit (reconnaissance
  de texte, modèle embarqué non génératif, sur l'appareil ; désactivé sous Windows).
- **Ne jamais lancer `flutter install`** : il désinstalle l'appli et efface les données d'Eric. Utiliser
  `flutter run`, ou `flutter build apk --debug` puis `adb install -r`.
- Installer un build (avec l'accord d'Eric) : arrêter l'appli, copier la base **et les images** dans `/home/eric/dev/scaleshade_backups/`
  (`adb exec-out run-as fr.gaelic.scaleshade tar -C app_flutter -cf - scaleshade.sqlite manual_pages kit_photos >
  scaleshade_v<schéma>_<date>.tar`, environ 62 Mo ; ajouter `scaleshade.sqlite-wal` s'il existe), vérifier l'archive
  (`tar -tf`, nombre d'images) et comparer l'empreinte de la base, `adb install -r`, lancer, puis vérifier la version de
  la base et que rien d'autre n'a changé.
- **Version de test** à côté de la vraie appli (`fr.gaelic.scaleshade.test`, « ScaleShade TEST », ses propres données) :
  `ORG_GRADLE_PROJECT_testApp=true flutter build apk --debug`. Même fichier `app-debug.apk` que la vraie : vérifier
  l'identifiant (`aapt2 dump packagename`) avant tout `adb install`.
- Version en bas du rail : `lib/core/app_info.dart` (`appBuild` + 1 à chaque lot livré, et `pubspec.yaml`) ; date
  du build par `--dart-define=BUILD_DATE="$(date '+%d/%m %H:%M')"` (bash), `"$(Get-Date -Format 'dd/MM HH:mm')"`
  (PowerShell) ou
  `--dart-define-from-file=.dart_tool/build_info.json` (écrit par la tâche VS Code « build date », qui demande PowerShell).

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
  `lib/features/<f>/` **à plat** (repository, écrans, dialogues dans le même dossier) : `backup`, `catalog`, `kits`, `manual`,
  `markers`, `needs`, `palette`, `parts`, `placements`, `reading`, `shopping`, `steps`, `stock`, `variants`, `workbench`.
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
| Stock | `StockItem` | pots fermés et ouverts (`closedCount`, `openedCount`), libellé et type si consommable (`consumableKind` : vernis brillant, vernis mat, assouplissant) | une peinture ou rien |
| Marque d'achat | `PurchaseMark` | commandé (`orderedAt`, à la place de `insteadOfPaintId`), article libre (`addedByHand`), note | une peinture ou un libellé |
| Maquette | `Kit` | nom, marque, référence, échelle, statut, numérotation des pièces (`partNumbering`), regroupement des séances décalques (`groupDecalSessions`) | pages, étapes, grappes, pièces, pastilles, planches |
| Page de notice | `ManualPage` | numéro, image, calque d'annotations | une maquette |
| Étape | `BuildStep` | numéro, terminée, sous-ensemble à part (`startsSubassembly`), sorte (`kind` : montage ou marquage final) et schéma d'un marquage | zones `StepZones` (une par page) |
| Grappe | `Sprue` | nom (lettre ou nom libre), nb de pièces, exemplaires, ordre | une maquette |
| Pièce | `Part` | numéro, grappe (ou aucune), nom affiché (`B12`, `26`), inutilisée | une maquette |
| Pastille | `PaletteSwatch` | numéro, code de la notice, schéma | une maquette, une peinture |
| Pose | `Placement` | position du repère de la pièce sur la page | une étape, une page, une pièce |
| Couleur de pose | `PlacementColour` | **peinte oui/non**, peinte après l'étape (`paintAfterStepId`, vide = avant montage) | une pose, une pastille (une pose peut n'en avoir aucune) |
| Marque de couleur | `ColourMark` | boîte du repère couleur imprimé, `paintAfterStepId`, peinte oui/non (marque sans pièce) | une étape, une page, une pastille |
| Renvoi d'étape | `StepLink` | boîte du renvoi imprimé (③ cerclé) ; l'étape reprend un sous-ensemble | une étape, l'étape reprise, une page |
| Planche de décalques | `DecalSheet` | origine (boîte ou commerce), marque, référence, état en stock ; pages de sa notice de marquage (`ManualPages.decalSheetId`), achat (`PurchaseMarks.decalSheetId`) | une maquette au plus |
| Décalque | `Decal` | numéro (texte, `14a`) ; naît à sa première pose | une planche |
| Pose de décalque | `DecalPlacement` | boîte du repère, schéma, état (à poser, posé, abîmé), sort d'un abîmé, lien vers une pose d'étape | une étape, une page, un décalque |
| Couleur d'un décalque peint | `DecalPlacementColour` | couleur peinte à la place d'un décalque abîmé | une pose de décalque, une pastille |
| Variante de schéma | `SchemeVariant` | nom, schéma de départ (`baseScheme`) ; active si `Kits.activeVariantId` | une maquette (4 au plus) ; planches et décalques réservés (`variantId`) |
| Couleur de variante | `VariantColour` | couleur demandée, pot choisi, numéro `5a` ou `V1` | une variante |
| Écarts d'une variante | `VariantSwatchTargets`, `VariantPlacements` + `VariantPlacementColours`, `VariantMarkTargets`, `DecalPlacementHidden` | correspondance, retouche d'une pose (avec « peinte »), marque, décalque masqué | une variante et l'élément de l'original |
| Suggestion refusée | `KeptPaintBefore` | « Garder la peinture avant » (lot 17c) : sous-ensemble entier ou non, variante ou schéma d'origine | une étape |
| Notes d'une variante | `VariantNote` | calque de notes propre à la variante (`annotations`) | une variante, une page |

Règles clés :
- Catalogue séparé du stock (l'appli connaît des peintures non possédées, pour proposer des équivalents).
- Le stock garde **une entrée par article** (peinture ou consommable) avec le nombre de pots, en sous-total
  fermés et ouverts. À 0 pot la ligne reste (« vide »). Besoins et liste d'achats se calculent (brique 8).
- « Peinte » est porté par chaque couleur de pose ; une pièce est peinte quand toutes ses couleurs le sont.
- Couleurs d'une étape = couleurs de ses poses + pastilles de ses marques de couleur (une marque ne se coche que sans pièce de sa couleur).
- Alertes, vue par couleur, pièces peintes et bilan sont **calculés** à partir des poses et du stock.
- Tout écran qui montre une couleur passe par `resolveScheme(kitId, variantId?)` (`palette/scheme.dart`).

## Base et fichiers (pièges transverses)

- Après une modification de `lib/core/database/tables.dart` : `dart run build_runner build`, monter
  `schemaVersion` (40 aujourd'hui) avec une migration ; `app_database.g.dart` est commité. Les clés étrangères sont
  coupées pendant `onUpgrade`. Tester une migration sur une copie de la vraie base avant la tablette
  (`test/migration_test.dart`).
- Lecture en plusieurs requêtes à suivre : `_db.watchTables({tables}, lecture)` (`core/database/table_watch.dart`), jamais
  `customSelect('SELECT 1')` : drift partage le flux de deux requêtes au même texte **sans comparer leurs tables**
  (build 27 : variante créée, jamais affichée).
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
  (`shopping_list.dart`, suit le filtre par maquette, seulement les articles à acheter) ; la comparaison des schémas
  y passe un tableau (`variants/comparison.dart`).
  Recherche : `lib/core/utils/text_search.dart` (ignore casse, accents, tirets, points).

## Décisions en bref (détail : `docs/decisions.md` ; ne pas rediscuter sans Eric)

- **Catalogue** : Vallejo, Tamiya, Mr. Hobby (codes `C28`), Revell Email Color (code = nombre seul, jamais lié à
  une autre marque), Citadel (code = nom, nom affiché une fois : `paintNameAfterCode`) : 2 489 peintures importées ; Humbrol (catalogue de départ seul). Correspondances sans références pivot (FS/RAL/RLM) ; en V1 :
  perso + « teintes voisines » (indicatif).
- **Stock** : un écran par ajout (« Suivant » / « Terminé ») ; ouverture d'un pot toujours manuelle.
- **Achats (brique 8)** : liste **calculée, non stockée** = besoins (`resolveScheme` des maquettes en préparation ou
  en cours + besoins ajoutés à la main) − stock ; consommables dans la V1 ; mélanges jamais comptés manquants.
  Commandés dans un écran à part (« Commandé », sous Achats dans le rail, chiffre en attente), réception par ligne
  ou par commande ; l'export ne contient que les articles à acheter. « À acheter » = manquante avec une peinture du
  catalogue (`SwatchReview.toBuy`) ; un code sans peinture est « à lier ».
- **Parcours** : pas commencée → en préparation → en cours → terminée ; onglets notice → tableau des couleurs →
  pièces → étapes → pastilles et poses → palette et bilan → « Lancer la maquette » (sans bloquer).
- **Notice** : saisie guidée ; la pose automatique des couleurs est abandonnée.
- **Décalcomanies** (brique 10) : suivi au décalque près, outil « Décal », page de marquage final ; vernis et
  assouplissant en besoins génériques ; planche du commerce sur une seule maquette. Page de marquage : choisie au
  découpage, une étape « Marquage final » par schéma (une ou plusieurs pages), hors numérotation du montage.
- **Avant / après montage** : choix par couleur à la pose (« Avant » par défaut), report à une étape plus loin ;
  étape cible supprimée → étape de la pose.
- **Établi et planning** : une maquette en cours s'ouvre sur son établi, au planning ; arbre de montage déduit des
  renvois d'étape saisis à la pose (case « Sous-ensemble à part » pour la Platz ; un sous-ensemble peut être repris
  plusieurs fois) ; ordre de montage personnel (`mountAfterStepId`) ; étapes validables dans le désordre avec
  garde-fou ; « après montage » débloqué quand l'étape cible est terminée ; séances par couleur (sans dates, une
  maquette à la fois). Repères calculés : sans peinture, prête à monter, bloquée par une peinture à acheter
  (filtres « Assemblage seul », « Bloquées »).
- **Planning par séances** (lot 17, vue par défaut) : montage puis peinture en alternance, calculé, jamais stocké ;
  couleurs regroupées sans séance en plus ni montage retardé ; deux arbres en vues secondaires ; suggestions « Monter
  d'abord, peindre ensuite » jamais appliquées d'office, refus définitif par étape et par schéma.
- **Variantes** : écarts seulement (correspondance, répartition guidée, retouche libre), 4 au plus, un seul schéma
  actif (`Kits.activeVariantId`) ; notes propres à chacune ; dupliquer copie tout sauf la planche réservée ;
  comparaison en lecture seule, export en Markdown.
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

Toutes les briques de la V1 sont livrées et validées (30/12/2026) ; sur la tablette : build 35, base en version 40.

| Brique | Contenu | État |
| --- | --- | --- |
| 0 à 8 | Socle, catalogue et stock, maquettes, notice, découpage, palette, établi, lecture guidée (7a–7e), achats (8.1–8.4) | validées |
| Ergonomie | lots 1 à 17 (liste : `docs/ergonomie.md` ; 17 = planning par séances) | validés (build 34, 01/01/2027 ; migrations 39 et 40) |
| Sauvegarde | lot 18 (`docs/specs_sauvegarde.md`) : 18a sauvegarder, 18b restaurer, 18c rappel | 18a validée (build 35, 01/01/2027, sans migration) ; 18b codée (build 36), à essayer dans la version de test puis à valider ; 18c à faire |
| Catalogue | catalogue complet (2 489 peintures, Revell et Citadel compris), pastilles reliées au catalogue | livré (migrations 29 à 31), build 16 ; trois noms Tamiya corrigés (migration 38, build 31) |
| 10 | Décalcomanies (10a à 10d ; détail : `docs/specs_decalques.md` §10) | validée (build 25, 30/12/2026 ; migrations 32 à 35) |
| 9 | Variantes de schéma (9a, 9b, 9c ; `docs/specs_variantes.md`) | 9a validée (build 28, migration 36) ; 9b validée (build 29, migration 37) ; 9c validée (build 30) |

Suite, dans l'ordre convenu :
0. **Lot 18** : valider la 18b (puis couper la sauvegarde automatique d'Android), ensuite 18c.
1. **Détecteur de repères** (§7 de `docs/specs_lecture_auto.md`) dès 10 à 20 notices vérifiées : il **propose**
   marques et pièces dans l'écran de pose.
2. Catalogue : table `paint_standard_refs` (champ `refs` du fichier), finitions Revell, quand Eric le décide.

En attente, à décider avec Eric : ergonomie de la pose guidée (« un peu bizarre ») ; passage de l'écran de pose et
de ses dialogues au style « Nuancier ».

Notices de test : Platz (cas n° 1) ; Revell 07242 Shelby GT 350 H (11 pages ; tableau page 4, plan page 5, étapes
pages 6 à 10).

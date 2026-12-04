# ScaleShade — contexte projet pour Claude Code

ScaleShade est une appli Flutter de suivi de maquettes pour Eric : notice annotée, plan de peinture par étape,
stock de peintures et correspondances de teintes entre marques. Les specs fonctionnelles complètes sont dans
`docs/specs.md`, et les écrans validés (charte, contenu, enchaînements) dans `docs/screens.md`, avec le
balisage des maquettes dans `docs/screens/`. À lire avant toute fonctionnalité ou écran.

## Sources de référence (hors dépôt, à ouvrir par Eric)

- Doc de specs (Claude Docs) : https://claude.ai/artifact/V2iVy5PWY6XBRANjVxypgG
- Maquettes des écrans (canvas Design, 14 écrans tablette paysage + 1 téléphone) :
  https://claude.ai/artifact/RBaZzHFuAkn8PK4M6uu3Dt
- `docs/specs.md` est une copie de travail des specs au 29/11/2026. En cas d'écart, demander à Eric.
- `docs/specs_lecture_auto.md` : spec de la brique 7 (lecture automatique, profils de notice, découpage 7a à 7d).
  À lire avant toute la brique 7.

## Cible et environnement

- Appareil principal : tablette Android avec stylet, en **paysage**. Le téléphone ne reçoit qu'un fichier
  (PDF ou Markdown) de la liste d'achats.
- Plateformes du projet : Android et Windows (Windows reporté : Visual Studio pas encore installé).
- Identifiant d'appli : `fr.gaelic.scaleshade`.
- SDK : Flutter 3.50.1 / Dart 3.14, installé dans `C:\Users\jegat\Documents\dev\flutter`.
- Éditeur : VS Code uniquement (pas Android Studio, qui ne sert qu'au SDK Android).
- **Fonctionne hors connexion, sans IA ni service en ligne.** Pas de compte, pas de cloud en V1.
  Exception validée par Eric le 04/12/2026 : la reconnaissance de texte ML Kit, petit modèle embarqué non
  génératif, qui tourne sur l'appareil (brique 7).

## Conventions de code

- Code, identifiants, commentaires et messages de commit **en anglais** (publication Microsoft Store prévue).
  Les textes affichés dans l'interface sont en français.
- Formatage : `dart format .` ; analyse : `flutter analyze` sans avertissement avant de rendre la main.
- Garder les dépendances au minimum et justifier chaque nouveau package.
- Eric débute en Flutter : expliquer les choix importants en français, simplement, et avancer par petites
  briques testables sur la tablette.

## Modèle de données V0 (noms de code proposés)

| Objet (FR) | Classe | Contenu principal | Liens |
| --- | --- | --- | --- |
| Marque | `Brand` | nom | → peintures |
| Peinture (catalogue) | `Paint` | gamme, code, nom, teinte (couleur) | une marque |
| Correspondance | `PaintMatch` | confiance (exacte / proche / approchante), source (fabricant / communauté / perso) | deux peintures |
| Stock | `StockItem` | nb de pots, nb ouverts, couleur habituelle | une peinture |
| Ligne d'achat | `ShoppingItem` | nb de pots, origine (bilan / racheter / manuel) | une peinture |
| Maquette | `Kit` | nom, marque, référence, échelle, statut, code-barres | pages, étapes, pièces, pastilles |
| Page de notice | `ManualPage` | numéro, image, calque d'annotations | une maquette |
| Étape | `BuildStep` | numéro, terminée, zone(s) sur la ou les pages | une maquette, 1 à 2 pages |
| Pièce | `Part` | référence (ex. B12), grappe | une maquette |
| Pastille | `PaletteSwatch` | numéro, code de la notice, schéma | une maquette, une peinture |
| Pose | `Placement` | position sur la page, **peinte oui/non** | une étape, une pièce, une pastille |

Règles clés :
- Catalogue séparé du stock (l'appli connaît des peintures non possédées, pour proposer des équivalents).
- Le stock compte les pots par référence, pas de fiche par pot.
- « Peinte » est porté par chaque pose (couleur par couleur) ; une pièce est peinte quand toutes ses poses le sont.
- Alertes, vue par couleur, tableau des pièces peintes et bilan sont **calculés** à partir des poses et du stock.

## Décisions déjà prises (ne pas rediscuter sans Eric)

- Marques prioritaires : Vallejo, Tamiya, Humbrol ; ajout d'autres marques possible. Mr. Color (marque
  « Mr. Hobby », GSI Creos) est aussi dans le catalogue de départ depuis le 04/12/2026, car les notices
  japonaises la citent (codes avec le « C » des pots : C28).
- Correspondances : tables des fabricants + tableaux de la communauté, **sans** références pivot (FS/RAL/RLM).
  Les exemples d'équivalences cités dans les specs et maquettes sont illustratifs, non vérifiés.
- Lecture automatique de la notice dès la V1 (tableau des couleurs, codes près des pièces, multilingue dont
  japonais), sur l'appareil, toujours corrigeable à la main.
- Découpage des étapes : proposé à partir des numéros d'étape repérés, corrigé à la main au stylet. Pas d'IA.
- Alerte « pièce non peinte » **en arrivant sur une étape**, pas en la validant ; choix « elle est peinte » ou « à peindre ».
- Entrée en stock : un écran par ajout, boutons « Suivant » et « Terminé ». Ouverture d'un pot toujours manuelle.
- « Racheter ? » quand le stock tombe à 0 et qu'une maquette en cours en a besoin, ou quand on ouvre le dernier
  pot neuf d'une couleur habituelle. Rien sinon.
- Liste d'achats envoyée par le menu de partage Android (PDF/Markdown) avec les équivalents écrits sous chaque
  ligne ; bouton « Je ne trouve pas » sur la tablette pour les achats en ligne.

## Choix techniques (validés le 01/12/2026)

- Base de données locale : SQLite via **drift** (tables typées, génération de code avec `build_runner`).
- Gestion d'état : **Riverpod**.
- Photos : **image_picker** (appareil photo / galerie) et **path_provider** (dossier privé), validés le 02/12/2026.
- Notice : **file_picker** + **pdfx** (import PDF, rendu par Android) et **image** (recadrage, JPEG), validés le
  02/12/2026.
- Toute autre dépendance : la proposer à Eric avec une phrase de justification avant de l'ajouter.
- Reconnaissance de texte (brique 7) : **ML Kit**, `google_mlkit_text_recognition`, décidé le 04/12/2026.
  Le package s'ajoute à la brique 7a. Points à vérifier à ce moment-là : les modèles doivent être **embarqués
  dans l'appli** (aucun téléchargement par les services Google Play, sinon pas de hors connexion) ; écriture
  latine d'abord, japonais en option. ML Kit ne tourne que sur Android et iOS : sous Windows, la lecture
  automatique est désactivée (saisie manuelle seulement).
- Repérage des cases et cercles de la notice : en Dart avec le package `image` déjà présent, sans OpenCV.
- Pas encore décidé : source et format d'import de la base de correspondances (chantier de données à part).

## Plan de développement V1

Avancer brique par brique. Chaque brique se termine par une appli qui se lance sur la tablette Android,
`flutter analyze` propre, un commit, et un court récapitulatif en français pour Eric de ce qu'il peut tester.
Ne pas commencer la brique suivante sans son accord.

0. **Socle** : structure des dossiers (par fonctionnalité sous `lib/features/`, code partagé sous `lib/core/`),
   thème d'après la charte de `docs/screens.md`, orientation paysage, rail de navigation (Maquettes, Stock,
   Achats, Catalogue) avec écrans vides, base drift initialisée avec les tables du modèle de données.
1. **Catalogue et stock** : écrans Stock (écran 9) et Ajouter un pot (écran 10, boutons Suivant / Terminé),
   petit catalogue de départ (quelques références par marque prioritaire), ajout manuel d'une référence absente.
2. **Maquettes** : liste des maquettes, fiche nouvelle maquette (écran 1), stock de boîtes, alerte doublon.
3. **Notice** : import des pages (photo, PDF), réorganisation, annotation au stylet sur calque (écran 2).
4. **Découpage des étapes** : zones manuelles d'abord, puis détection des numéros d'étape (écran 2b).
5. **Palette, bilan et correspondances** (écran 3).
6. **Établi** : pastilles et poses, reprise, alerte d'arrivée, étape en cours, pièces peintes (écrans 4 à 8).
7. **Lecture automatique** : tableau des couleurs et pré-placement des pastilles, sur l'appareil. Découpée en
   7a (moteur ML Kit, préparation des pages, numéros d'étape → zones proposées), 7b (tableau des couleurs →
   pastilles), 7c (codes près des pièces → poses pré-placées), 7d (profils de notice et calibrage).
   Détail dans `docs/specs_lecture_auto.md`.
8. **Achats** : liste, partage PDF / Markdown, « Je ne trouve pas » (écrans 11 et 12).

Brique 0 validée par Eric sur la tablette le 02/12/2026.
Brique 1 validée le 02/12/2026 (avec en plus : édition/suppression de références, liste des gammes par
marque, écran « Gérer le catalogue », icône de l'appli fournie par Eric).
Brique 2 validée le 02/12/2026 (avec en plus : marques de maquettes en liste + « Gérer les marques »).
Stock : une couleur non habituelle qui tombe à 0 pot sort du stock ; une habituelle reste, « épuisé ».
Brique 3 validée le 02/12/2026 (avec en plus : dupliquer une page, réinitialiser la notice).
Reporté hors brique 3 : redressement automatique des photos prises de biais (avec la brique 7).
Brique 4 validée le 02/12/2026 (zones à la main, avec en plus : zoom à deux doigts et boutons, « Toute la page »).
Brique 5 validée le 04/12/2026 (avec en plus : correspondances perso gérées depuis le Catalogue, colonne
« Corresp. »).
Brique 6 découpée avec Eric en 6a (grappes, pose des pastilles), 6b (reprise, arrivée, étape en cours),
6c (pièces peintes). 6a validée le 04/12/2026. 6b validée le 04/12/2026 (avec « Racheter ? » sur les pots).
6c validée le 04/12/2026 (avec en plus : un point par couleur sur les pièces à plusieurs couleurs).
Brique 6 terminée. 7a validée le 04/12/2026 (lecture des numéros d'étape, redressement des photos de biais).
7b validée le 05/12/2026 (tableau des couleurs ; avec en plus : choix de la page et du format de notice
Platz / Tamiya, étape dessinée placée à son rang avec décalage des suivantes).
Brique en cours : 7c (codes près des pièces). Eric a ajouté une maquette Revel, à notice d'un autre format.
Décidé le 04/12/2026 : « repérer les grappes » = les deux (déclarer les grappes de la boîte : lettre, nombre de
pièces ; et marquer la page du plan des grappes dans la notice), pour la brique 6.
Décidé le 04/12/2026 : correspondances de la brique 5 = correspondances perso (exacte / proche / approchante),
plus « teintes voisines en stock » par distance de couleur, marquées aperçu indicatif. L'import des tables
fabricants / communauté reste un chantier à part.
Décidé avec Eric : la détection automatique des numéros d'étape est faite à la brique 7, avec le moteur de
reconnaissance de texte choisi une seule fois pour toute la lecture automatique.
Reporté hors brique 1 : scan du code-barres du pot (nouveau package caméra à proposer), « Racheter ? » au stock
à 0 quand une maquette en cours en a besoin (brique 6, quand les pastilles existeront).
Reporté hors brique 2 : scan du code-barres de la boîte (mobile_scanner, refusé pour l'instant par Eric).
« Enregistrer et ouvrir la boîte » passe la maquette en cours ; l'import de la notice viendra en brique 3.
Revue de design du 04/12/2026 appliquée et validée : pastilles posées décalées avec un trait
vers la pièce, liste d'achats simple (lignes, retrait avec annulation ; partage à la brique 8), code à côté
des pastilles, orange réservé aux actions et à la sélection (cases, interrupteurs, boutons texte neutres ;
cases « peinte » en vert).

## Repères techniques

- Après toute modification de `lib/core/database/tables.dart` : `dart run build_runner build`, puis monter
  `schemaVersion` avec une migration dès que l'appli tourne avec des vraies données. `app_database.g.dart`
  est généré mais commité.
- Positions sur une page de notice (zones, poses) : fractions de la taille de la page (0 à 1).
- Table en plus du modèle V0 : `StepZones` (zones rectangulaires d'une étape, une par page couverte).
- Table `KitBrands` (marques de maquettes, liste de départ + « Gérer les marques ») : `Kits.manufacturer` garde le
  nom en texte, renommer une marque met à jour les maquettes. L'alerte doublon porte sur la référence seule.
- Catalogue de départ : `lib/core/database/starter_catalog.dart`, inséré à la création de la base et par la
  migration 1 → 2 (idempotent). Teintes = aperçus approximatifs. Pour ajouter une marque à une base existante,
  migration avec `seedStarterCatalog(this, brands: {...})` (ne fait pas revenir les références supprimées des
  autres marques) ; exemple : migration 8 → 9 pour Mr. Color.
- Accès aux données par fonctionnalité : `CatalogRepository`, `StockRepository` (+ providers Riverpod à côté).
- Recherche de peintures : `lib/core/utils/text_search.dart` (ignore casse, accents, tirets et points).
- Photos : copiées par `PhotoStore` (`lib/core/files/photo_store.dart`) dans le dossier privé ; la base stocke un
  chemin relatif (`kit_photos/….jpg`). Supprimer le fichier quand la fiche ou la photo est supprimée.
- Sources de l'icône dans `assets/icon/` (hors assets Flutter, non embarquées).
- Notice : pages dans `manual_pages/kit_<id>/`, normalisées en JPEG (côté max 2400 px, taille en base). Calque
  d'annotations en JSON (`features/manual/annotations.dart`), coordonnées en fractions de la page. Le stylet
  dessine, le doigt zoome (option « Dessiner au doigt »). Toucher une maquette ouvre sa notice (onglet « 1 Fiche »).
- Découpage : `features/steps/` ; numéros d'étape toujours continus (renumérotés après chaque changement),
  une zone par page et par étape. Supprimer/recadrer une page efface ses zones ; réinitialiser la notice efface
  les étapes (`removeEmptySteps`).
- Correspondances : `features/catalog/match_repository.dart` (`MatchIndex`, dans les deux sens) ; fenêtre
  `paint_matches_dialog.dart` depuis le Catalogue ; lignes de peinture communes dans `paint_tile.dart`.
- Pose : `features/placements/` (grappes `Sprues`, pièces créées à la première pose et supprimées quand plus
  utilisées, `StepPageView` affiche la zone d'une étape, coordonnées en fractions de la page entière).
  Fusionner / couper des étapes déplace les poses (`step_repository.dart`). `Kits.spruePlanPageId` = page du plan.
- Palette : `features/palette/`. `PaletteSwatches.manualPaintId` = peinture citée par la notice ;
  `paintId` = choix d'Eric, null = proposition automatique (même référence en stock, sinon meilleur équivalent
  en stock, sinon manquante), recalculée à chaque changement de stock (`palette_review.dart`). Schéma choisi :
  `Kits.scheme` ; pastille `scheme` null = commune à tous les schémas. Numéros de pastilles continus.
- Pièces peintes (écran 8) : `features/workbench/painted_parts.dart` (calcul : peinte, bloquante, partielle,
  plus tard, sans couleur) et `painted_parts_screen.dart` ; ouvert depuis la reprise et l'écran d'étape.
- Lecture automatique : `features/reading/` (analyse d'image en Dart pur dans un isolate : `page_analysis.dart` ;
  cases d'étape copiées sur une planche lue en une fois par ML Kit : `marker_reader.dart` ; zones proposées :
  `step_detection.dart`). Modèle latin ML Kit embarqué (hors connexion). Résultat par page dans `PageReadings`
  (JSON). `StepZones.isProposed` = zone proposée « à vérifier », devient celle d'Eric dès qu'il la touche ou la
  modifie ; une lecture ne remplace les étapes que si la maquette n'a aucune étape à Eric (sinon aperçu bleu).
- Tableau des couleurs (7b) : `features/reading/colour_table.dart` (colonne de cases noires à pas régulier,
  complétée par sondage), `colour_table_reading.dart`, `colour_table_repository.dart` et
  `colour_table_screen.dart` (ouvert depuis la section « Couleurs de la notice » de l'écran 2). Table
  `ColourTableRows` : `swatchId` null = ligne « à vérifier » ; valider crée la pastille (ou rejoint celle du
  même `manualCode`). Relire ne remplace que les lignes non validées. Profils `ColourCodeProfile.platz` (cases noires) et `.tamiya` (codes écrits, `writtenCodes`/`writtenRows`), choisis
  d'après `Kits.manufacturer` et modifiables dans la fenêtre de choix de la page ; profil Platz
  (« 28 » → « C28 », marque « Mr. Hobby »). Les petites cases sont agrandies avec lissage et seuil propre à
  la case sur la planche (`contactSheet`), sinon ML Kit lit mal.
- Redressement d'une photo de biais : « Recadrer » › « Photo de biais » (`crop_screen.dart`) ; coins de la feuille
  repérés et homographie dans `features/manual/page_images.dart` (`findSheetCorners`, `rectifyPage`).
- Ne jamais lancer `flutter install` sur la tablette : il désinstalle l'appli et efface ses données. Utiliser
  `flutter run`.
- Conflit de noms : la classe drift `Paint` masque le `Paint` de Flutter ; dans un fichier qui dessine, importer
  `app_database.dart` avec `show`.
- Polices embarquées dans `assets/fonts` (pas de téléchargement à l'exécution, appli hors connexion).
- SQLite est compilé pour Android : il faut le NDK 28.2 dans le SDK Android (installé le 01/12/2026).

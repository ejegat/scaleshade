# ScaleShade — contexte projet pour Claude Code

ScaleShade est une appli Flutter de suivi de maquettes pour Eric : notice annotée, plan de peinture par étape,
stock de peintures et correspondances de teintes entre marques. Les specs fonctionnelles complètes sont dans
`docs/specs.md`, et les écrans validés (charte, contenu, enchaînements) dans `docs/screens.md`, avec le
balisage des maquettes dans `docs/screens/`. À lire avant toute fonctionnalité ou écran.

## Sources de référence (hors dépôt, à ouvrir par Eric)

- Doc de specs (Claude Docs) : https://claude.ai/artifact/V2iVy5PWY6XBRANjVxypgG
- Maquettes des écrans (canvas Design ; les 12 écrans tablette paysage + 1 téléphone retenus sont décrits dans
  `docs/screens.md`, avec les écrans ajoutés pendant le développement) :
  https://claude.ai/artifact/RBaZzHFuAkn8PK4M6uu3Dt
- `docs/specs.md` est une copie de travail des specs au 29/11/2026, alignée sur le développement le 06/12/2026
  (la doc claude.ai n'a pas reçu ces mises à jour). En cas d'écart, demander à Eric.
- `docs/specs_lecture_auto.md` : spec de la brique 7 (lecture automatique, profils de notice, découpage 7a à 7d,
  cas de référence Platz **et Revell**). À lire avant toute la brique 7. Copie aussi dans le projet claude.ai
  « Application Gestion Maquette » (`specs/SPEC_notice_autodetection.md`), avec
  `specs/SOURCES_catalogue_peintures.md` (sources du catalogue, dont Revell).
- `docs/specs_variantes.md` : spec de la brique 9 (variantes de schéma de peinture : remplacer, scinder,
  comparer, schéma actif). À lire avant la brique 8 (exigence `resolveScheme`) et avant toute la brique 9.
  Copie dans le projet claude.ai (`specs/SPEC_variantes_schema.md`).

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
- Lecture automatique, décisions du 05/12/2026 (notice Revell 07242, Shelby GT 350 H, cas de référence n° 2) :
  - ML Kit ne se ré-entraîne pas : on enrichit la lecture par les **profils de notice**, jamais par le modèle.
  - Numérotation des pièces = réglage du profil : `lettered` (Platz, Tamiya : `B28`) ou `sequential` (Revell :
    `26` seul, numéro unique dans la maquette). En `sequential`, une pièce sans grappe n'est **pas** « à vérifier ».
  - Revell : couleurs désignées par une **lettre** (A à N) dans un drapeau (case + chevron) qui vise la pièce
    dessinée ; tableau page 4 lettre → code Revell Email Color (dernier nombre de la 1re ligne du bloc).
    Pièces : cercle = plastique, triangle = chromée, carré = transparente. Grand nombre gras sans cadre =
    sous-ensemble (pas une pièce). Étapes : chiffre détouré dans un cadre.
  - Plan des pièces (Revell page 5) : numéros lus = liste des pièces existantes ; fond gris = pièce inutilisée.
    **Grappes tracées à la main** par Eric sur cette page (outil de zones de la brique 4), pas de détection auto.
  - **Mélanges** (Revell J = 50 % 302 + 50 % 378) : une seule pastille, `manualCode` « 302 + 378 (50/50) », sans
    `manualPaintId`, « à vérifier », **pas de lien avec le stock en V1**.
  - **Couleur sans pièce** : posée librement sur la page à l'endroit lu, sans pièce, « à vérifier ». Sa règle de
    validation (attribuer une pièce ou non) sera décidée à l'usage, en 7c-2.
  - **Décalcomanies ignorées en V1** : leurs repères (case « DECAL n », numéro cerclé Platz) servent seulement à
    être écartés.
  - Revell absent du catalogue : ajout reporté à une **reconstruction du catalogue** après la brique 7. En
    attendant, une pastille Revell garde son code lu sans peinture liée.
  - Ordre : la brique 7 (7c, 7d) est terminée **avant** la brique 8 (Achats).
- Variantes de schéma, décisions des 05 et 06/12/2026 (détail dans `docs/specs_variantes.md`) :
  - Une variante n'enregistre que des **écarts** par rapport à l'original (le schéma de la notice tel que lu) :
    **remplacer** une pastille (toutes ses poses suivent) ou **scinder** (certaines poses passent sur une
    pastille propre à la variante). Scinder est **dans la V1**. Fusionner = même peinture sur deux pastilles.
  - **4 variantes au plus** par maquette, à côté de l'original.
  - Un seul **schéma actif** (`Kits.activeVariantId`, null = original) pour la réalisation : la notice, les
    étapes, le bilan, le stock et les achats n'affichent que lui, sans rappel de l'ancien code.
  - Une seule fonction de résolution, `resolveScheme(kitId, variantId?)`, pour tout écran qui montre une couleur.
  - Hors V1 : peindre une pièce que la notice ne peint pas. Export Markdown de la comparaison : facultatif, fin de 9c.
  - À confirmer avec Eric au début de la 9a : variante partant d'un schéma A/B/C (`baseScheme`), variante =
    couleur demandée (le pot reste proposé par `palette_review.dart`), pastilles scindées numérotées 5a, 5b.
- Consommables (mastic, apprêt, vernis, en simple présence) : **après la V1** (décidé le 06/12/2026).
- Parcours de préparation, revu avec Eric le 06/12/2026 (détail dans `docs/specs.md`, parcours 1) :
  - **4 statuts** : pas commencée → **en préparation** → en cours → terminée. Une maquette créée ne se lance pas
    tout de suite : elle passe par la préparation.
  - Ordre de la préparation : import de la notice → **tableau des couleurs** → **grappes** → étapes et poses →
    schéma (original ou variantes) → bilan → **« Lancer la maquette »**.
  - **Grappes** : étape à part, avant la détection, **pour toutes les marques** (plus seulement Revell) ; la
    numérotation des pièces varie selon les marques (`partNumbering` à élargir en 7d).
  - **« Lancer la maquette »** : montre les couleurs manquantes du schéma actif avec la première étape où elles
    servent, propose de les envoyer en liste d'achats, **sans bloquer** (achats possibles en cours de route) ;
    passe la maquette en cours. À l'écran Reprise, une couleur manquante pour l'étape en cours ou la suivante
    est signalée.
  - Technique de peinture (le « comment ») : **après la V1**.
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
   **Exigence (décidée le 05/12/2026)** : la liste d'achats et le bilan lisent la palette par
   `resolveScheme(kitId, activeVariantId)` dès cette brique ; au début, la fonction ne renvoie que l'original
   (s'appuie sur `palette_review.dart`). Le module d'export Markdown est réutilisable (tableau → fichier `.md`
   → partage), pour la brique 9.
9. **Variantes de schéma** (décidée le 05/12/2026, après la brique 8) : 9a (tables, `resolveScheme` complet,
   branchement des écrans existants, écran Schémas, remplacer, éditeur avant → après), 9b (scinder au stylet
   ou par liste, pastilles 5a/5b, poses « à vérifier »), 9c (comparaison, dupliquer ; export Markdown
   facultatif). Détail dans `docs/specs_variantes.md`.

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
Brique en cours : 7c (codes près des pièces), découpée avec Eric le 05/12/2026 en 7c-1 (lecture des pièces et
des cases couleur, aperçu sur l'écran Pastilles sans rien créer) et 7c-2 (poses proposées « à vérifier », toucher
pour valider, glisser, corbeille, « Tout valider pour cette étape »). Décidé : une case couleur sans nom de pièce
à côté (reliée au dessin par un trait) devient une pose libre à l'endroit de la case, sans pièce (règle de
validation à décider à l'usage, voir « Décisions déjà prises »).
Eric a ajouté une maquette Revell (07242) dont la notice change plusieurs hypothèses du code déjà écrit :
voir « Reprises à faire pour Revell » (fin de ce fichier) avant de continuer la 7c.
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
(Changé le 06/12/2026 : elle passe « en préparation », voir « Reprises à faire pour le parcours », point 1.)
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
- Pose : `features/placements/` (grappes `Sprues` à lettre ou à nom, voir parcours point 3 ; pièces créées à la
  première pose et supprimées quand plus utilisées, `StepPageView` affiche la zone d'une étape, coordonnées en fractions de la page entière).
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
- Codes près des pièces (7c) : `features/reading/part_codes.dart` (cases trouvées par fenêtre glissante sur une
  image intégrale, `findCodeBoxes`, à la taille mesurée sur le tableau validé ; repères de pièce lus par ML Kit,
  lettre de grappe déclarée ; mot collé « C833 » coupé à la case ; case dans une phrase « in ■6 » écartée ;
  `partNextTo` : nom au-dessus, dessous, à gauche ou à droite) et `part_code_reading.dart` (pages ayant une zone
  d'étape ; résultat dans `PageReadings` sous `codeMarks`, fusionné avec la lecture des étapes par
  `savePageReading`). Aperçu sur l'écran Pastilles (bouton « Lire les couleurs des pièces », interrupteur
  « Lecture »). Exige un tableau des couleurs validé.
- Tableau Revell (reprises 1 et 2, 06/12/2026) : `features/reading/flag_table.dart` (drapeaux repérés en Dart,
  bandes agrandies + ligne des lettres seules sur une planche lue une fois par ML Kit ; code = dernier nombre de la
  1re ligne ; mélange « 302 + 378 (50/50) », couches « 99 puis 731 »). `ColourTableRows.label` = repère imprimé
  (`A`, `28`), `code` = code catalogue (`C28`, `99`) ; migration 11 → 12. Un code Revell (nombre seul) n'est jamais
  lié à la peinture d'une autre marque. `ColourCodeProfile.forKit` : profil de la marque, sinon déduit des lignes ;
  marque inconnue sans lignes = format demandé à Eric.
- Étapes Revell (reprise 7, 06/12/2026) : `features/reading/framed_steps.dart`. La page est une grille : cadres =
  grandes zones de papier (`findBlobs(paper: true)`) ; une étape = un numéro détouré dans un coin (trait au-dessus
  et à gauche), rempli (`fillOutlines`, les trous des 0/8/9 restent blancs) puis lu sur une planche, et relu seul
  si ML Kit le manque. Zone = le cadre depuis le trait au-dessus du numéro (cadre en L). Numéro non lu ou hors de
  l'ordre : déduit de ses voisins (`planFramedSteps`) ; un doublon en fin (vue des décalcomanies) est mis de côté.
  Profil `StepMarkerProfile.revell` (`framed`), choisi d'après la marque de la maquette.
- Redressement d'une photo de biais : « Recadrer » › « Photo de biais » (`crop_screen.dart`) ; coins de la feuille
  repérés et homographie dans `features/manual/page_images.dart` (`findSheetCorners`, `rectifyPage`).
- Ne jamais lancer `flutter install` sur la tablette : il désinstalle l'appli et efface ses données. Utiliser
  `flutter run`.
- Conflit de noms : la classe drift `Paint` masque le `Paint` de Flutter ; dans un fichier qui dessine, importer
  `app_database.dart` avec `show`.
- Polices embarquées dans `assets/fonts` (pas de téléchargement à l'exécution, appli hors connexion).
- SQLite est compilé pour Android : il faut le NDK 28.2 dans le SDK Android (installé le 01/12/2026).

## Reprises à faire pour Revell (relevé du 05/12/2026)

Le code des briques 4, 6, 7a, 7b et 7c-1 suppose des notices Platz. À reprendre, par petites étapes validées
par Eric, sans casser le cas Platz (tests existants verts, ajouter des tests sur la notice Revell) :

1. **Profil de couleurs** (`features/reading/colour_table.dart`) : `ColourCodeProfile.forManufacturer` renvoie
   Platz pour toute marque autre que Tamiya, donc la maquette Revell est lue avec le profil Platz. Ajouter
   `ColourCodeProfile.revell` (nouveau `CodeStyle`, ex. `letterFlags` : lettre dans un drapeau, tableau en blocs
   par lettre, code = dernier nombre de la 1re ligne, mélange « n % code + n % code ») et, pour une marque sans
   profil, demander le format plutôt que prendre Platz.
2. **Tableau des couleurs** (`ColourTableRows`) : distinguer le **repère imprimé** près des pièces (`A`, `28`)
   du **code catalogue** (`99`, `C28`) : colonne en plus (ex. `label`), migration 11 → 12. Mélange : une ligne,
   code « 302 + 378 (50/50) », pas de peinture du catalogue. La liste fermée de la 7c devient la liste des
   repères (`label`), pas des codes.
3. **Repères de pièce** (`features/reading/part_codes.dart`) : `PartCodeRules.isPart(letter, number)` et les
   motifs `^[A-Z][0-9]…` supposent une lettre de grappe. Ajouter le mode `sequential` : numéros dans un cercle,
   un triangle ou un carré (formes repérées en Dart, comme les cases), contrôlés par la liste du plan des pièces ;
   écarter sous-ensembles (grand nombre gras sans cadre) et cases « DECAL n ».
4. **Couleur → pièce** (`partNextTo`) : chez Revell, le drapeau vise le **dessin** ; la pose va à la pointe du
   chevron et la pièce est celle dont le trait de rappel aboutit le plus près. Garder la règle Platz (nom
   au-dessus, dessous, à gauche, à droite) pour le profil Platz.
5. **Grappes et pièces** (`tables.dart`, `features/placements/`) : `Sprues` (lettre + nombre de pièces) et
   `Parts.sprue` (lettre, non nul) supposent des grappes à lettres. Pour Revell : grappe = zone tracée sur la
   page du plan (`Kits.spruePlanPageId` existe déjà) avec un nom donné par Eric (ex. colonnes `pageId`,
   `left/top/width/height` nullables dans `Sprues`) ; `Parts.sprue` vide tant que les grappes ne sont pas
   tracées ; `Parts.isUnused` (pièce grisée sur le plan). Adapter `sprues_dialog.dart` et le choix de pièce.
   **Étendu le 06/12/2026** : devient l'étape « Grappes » commune à toutes les marques (voir « Reprises à faire
   pour le parcours », point 3).
6. **Poses proposées** (7c-2, `Placements`) : `partId` est non nul ; une pose libre sans pièce exige de le rendre
   nullable (à valider avec Eric au début de 7c-2), plus `isProposed` et `confidence`.
7. **Numéros d'étape** (`step_detection.dart`, `page_analysis.dart`) : faits pour des cases noires pleines.
   Revell : chiffres détourés dans des cadres ; si le chiffre est mal lu, numéroter d'après l'ordre des cadres
   (« à vérifier »). Un cadre sans pièce ni couleur (page 11 : vue des décalcomanies, numérotée « 26 » en
   double) est proposé incertain.
8. **Profils de notice** (7d) : regrouper ces réglages (étapes, `partNumbering`, formes des pièces, repères
   ignorés, couleurs, tableau, plan des pièces) dans les profils `ManualProfiles`, Platz, Tamiya et Revell
   fournis.

Ordre proposé : 1 et 2 (tableau Revell lisible et validable), puis 3 à 6 dans la 7c, 7 et 8 dans la 7d.
Fait : 1 et 2 (06/12/2026, « 99 puis 731 » pour deux couches accepté par Eric) ; 7 avancée le 06/12/2026, car la
lecture des codes (7c) ne lit que les pages ayant une zone d'étape (27 étapes trouvées sur la notice 07242).
Notice de test : Revell 07242 (11 pages ; tableau page 4, plan des pièces page 5, étapes pages 6 à 10).

## Reprises à faire pour le parcours (relevé du 06/12/2026)

Parcours de préparation revu avec Eric (voir `docs/specs.md`, parcours 1). Par petites étapes validées par Eric :

1. **Statut « en préparation »** : nouvelle valeur du statut de `Kits` (migration ; les maquettes existantes
   gardent leur statut), filtre « En préparation » sur l'écran Maquettes. « Enregistrer et ouvrir la boîte » et
   « Préparer la maquette » passent la maquette en préparation, plus en cours.
2. **Ordre de la préparation** : enchaînement couleurs → grappes → étapes → poses → schéma et bilan dans la fiche
   maquette (ordre des onglets ou guide de préparation, à voir avec Eric sur la tablette).
3. **Étape Grappes commune à toutes les marques** (absorbe la reprise Revell n° 5) : `Sprues` avec nom libre
   (lettre ou nom donné par Eric), nombre de pièces, nombre d'exemplaires, zone facultative sur la page du plan
   (`pageId`, rectangle nullables) ; `Parts.sprue` vide tant que la grappe n'est pas connue ; `Parts.isUnused`.
   Lecture des numéros du plan des pièces quand le profil en a un.
4. **« Lancer la maquette »** : dialogue des couleurs manquantes du schéma actif (par `resolveScheme`), avec la
   première étape où chacune sert (d'après les poses), envoi en liste d'achats, non bloquant ; la maquette passe
   en cours.
5. **Reprise** : signaler une couleur manquante pour l'étape en cours ou la suivante, avec accès à la liste
   d'achats.
6. **`partNumbering` élargi** (numéro puis lettre `28B`, numérotation qui repart à 1 par grappe sans lettre
   imprimée) : en 7d, avec les profils de notice.

Ordre proposé : 1 tout de suite (petit) ; 2 et 3 avant la 7c-2 (les poses s'appuient sur les grappes) ; 4 et 5
avec la brique 8 (ils s'appuient sur `resolveScheme` et la liste d'achats) ; 6 en 7d.
Fait : 1 (06/12/2026). `KitStatus.preparing` (statut stocké par son nom, sans migration) ; bandeau « Préparer la
maquette » sous l'en-tête des onglets d'une maquette du stock de boîtes ; « Lancer la maquette » (écran Pastilles,
ex-« Terminer la préparation ») seulement pour une maquette en préparation, en attendant le dialogue du point 4.
Fait : 2 (06/12/2026, forme choisie par Eric : onglets + prochaine étape). `KitHeader` montre 7 onglets dans l'ordre
(`PrepStep` dans `features/kits/preparation.dart` : Fiche, Notice, Couleurs, Grappes, Étapes, Pastilles, Palette et
bilan ; Grappes ouvre encore la fenêtre `sprues_dialog.dart`), ✓ sur les étapes faites (calculées par
`preparationProvider` d'après les données : pages, tableau sans ligne à vérifier, grappes, étapes sans zone proposée,
poses), et pour une maquette en préparation une barre « Prochaine étape » avec Continuer et « Lancer la maquette »
(toujours possible, non bloquant ; mis en avant quand les 5 étapes sont faites).
Fait : 3a (06/12/2026, migration 12 → 13). `Sprues.name` (ex-`letter`) : lettre imprimée (1 ou 2 lettres, `isLetterSprue`,
pièces « B12 » choisies dans une grille) ou nom libre (« Carrosserie », pièce = numéro tapé, rattachée à la grappe
choisie) ; `copies` ; zone facultative `pageId` + rectangle (pas encore tracée). `Parts.sprue` nullable (grappe
inconnue, ex. « 26 » lu sans lettre ; une pièce sans grappe prend celle choisie à la pose) ; `Parts.isUnused`
(pas encore rempli). Renommer ou supprimer une grappe à nom déplace ou détache ses pièces ; une pièce « B12 » garde
sa lettre.
Fait : 3b-1 (06/12/2026). Écran Grappes (`features/placements/sprues_screen.dart`, onglet « 4 Grappes ») : choix de la
page du plan (`Kits.spruePlanPageId`), un rectangle tracé sur le plan déclare une grappe (ou trace la zone de la
grappe sélectionnée qui n'en a pas), zones déplaçables, « Effacer la zone ». `ZoneEditor` est générique (`EditorZone` :
id, rectangle, libellé, groupe), partagé avec le découpage des étapes. La fenêtre `sprues_dialog.dart` reste pour
l'écran Pastilles (`editSprue`, `deleteSprueAsked` partagés).
Fait : 3b-2 (06/12/2026, migration 13 → 14). « Lire les numéros du plan » sur l'écran Grappes : ML Kit lit la page
puis ses 4 quarts agrandis ×2 (`features/reading/parts_plan.dart`, `parts_plan_reading.dart`) ; numéros de 1 à 3
chiffres, hors phrases et titres ; fond gris = pièce inutilisée, repéré au nombre de petits points d'encre autour
du numéro (seuil 25 pour 1000 px², calibré sur la Revell 07242). Résultat dans `PageReadings` (`planParts`,
`planValidated`) ; toucher une case corrige « inutilisée ». « Valider les pièces » crée les pièces
(`features/placements/plan_parts.dart`, `Parts.fromPlan`), chacune dans la grappe dont la zone la contient (la plus
petite), et elles suivent quand une zone change. Une pièce du plan reste sans couleur posée ; une pièce que le plan
ne liste plus part, sauf si une couleur y est posée. Le choix de pièce montre la grille des pièces du plan d'une
grappe à nom (inutilisées grisées et barrées).

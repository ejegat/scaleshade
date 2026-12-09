# ScaleShade — décisions prises avec Eric

Détail et dates des décisions résumées dans `CLAUDE.md`. Ne pas rediscuter sans Eric. Ajouter les nouvelles
décisions ici (datées), et ne remonter dans `CLAUDE.md` que la règle courte.

## Peintures et achats

- Marques du catalogue : Vallejo, Tamiya, Humbrol, Mr. Color (marque « Mr. Hobby », codes `C28`). Revell viendra
  avec la **reconstruction du catalogue** après la brique 7 ; d'ici là une pastille Revell garde son code sans
  peinture liée, et un code Revell (nombre seul) n'est jamais lié à une autre marque.
- Correspondances : tables des fabricants + tableaux de la communauté, **sans** références pivot (FS/RAL/RLM).
  En V1 pour l'instant : correspondances perso + « teintes voisines en stock » (aperçu indicatif). Source et
  format d'import des tables : chantier à part, non décidé. Les équivalences citées dans les specs sont illustratives.
- Le stock garde une entrée par article (peinture ou consommable) avec le nombre de pots, en sous-total fermés
  et ouverts (Eric, 06/12/2026). À 0 pot la ligne reste (« vide »).
- Entrée en stock : un écran par ajout (nombre de pots fermés et ouverts, ou un consommable nommé), « Suivant »
  et « Terminé ». Écran Stock : − / + pour les fermés et les ouverts, total. Ouverture d'un pot toujours
  manuelle : « Pot ouvert » = un fermé devient ouvert ; « Pot terminé » = un ouvert de moins (un fermé sinon).
- **Brique 8 refondue le 06/12/2026** (plan validé, sous-étapes 8.1 à 8.4) : plus de couleurs habituelles ni de
  « Racheter ? » ; **consommables dans la V1** (libellé libre). La liste d'achats n'est pas
  stockée : besoins (`resolveScheme` des maquettes en préparation ou en cours + besoins ajoutés à la main) moins
  le stock. Un article est à acheter s'il est requis et absent ou à 0 pot. Marques d'achat pour « Commandé » et les
  articles libres ; « Reçu » ajoute des pots fermés (nombre choisi). « Je ne trouve pas » → « Choisir » commande
  l'équivalent à la place ; à « Reçu », il devient la peinture choisie des pastilles. Mélanges jamais comptés manquants.
- Liste d'achats partagée par le menu Android (PDF/Markdown), équivalents écrits sous chaque ligne ; « Je ne
  trouve pas » sur la tablette. Équivalents = correspondances perso, puis teintes voisines du catalogue dans
  les autres marques (« teinte voisine », indicatif).
- **Mélanges** (Revell J = 50 % 302 + 50 % 378) : une pastille, code « 302 + 378 (50/50) », sans peinture liée,
  sans lien avec le stock en V1. Deux couches : « 99 puis 731 ».
- Besoins (8.2) : un ajout à la main sur une peinture de la palette rejoint sa ligne (choix d'Eric, 08/12/2026).
- **Écran « Commandé » séparé de la liste d'achats** (ergonomie lot 5, Eric, 09/12/2026) : entrée du rail
  juste sous « Achats », chiffre des articles en attente sur l'icône (masqué à 0). Articles regroupés par date
  de commande ; « Reçu » ouvre la réception sur la ligne même (compteur des pots fermés, « Mettre en stock »,
  « Annuler »), sans dialogue ; « Tout réceptionner » l'ouvre sur toute la commande (1 pot fermé par ligne,
  ajustable, ligne retirable si pas arrivée), puis un seul « Mettre en stock ». La liste d'achats n'a plus de
  section « Commandé » ; l'export (PDF/Markdown) ne contient **que les articles à acheter**.

## Parcours de préparation (détail : `docs/specs.md`, parcours 1)

- 4 statuts : pas commencée → **en préparation** → en cours → terminée.
- Ordre : notice → tableau des couleurs → pièces → étapes → pastilles et poses → palette et bilan →
  **« Lancer la maquette »**.
- Onglet **Pièces** (7c, remplace l'onglet Grappes et le plan des pièces) : par grappe (nom, nb de pièces,
  exemplaires → A1 à A30 créées) ou numéro simple (1 à N, Revell), choisi par maquette (`Kits.partNumbering`).
- « Lancer la maquette » : couleurs manquantes du schéma actif avec la première étape où elles servent, envoi en
  liste d'achats, **sans bloquer** ; passe la maquette en cours. La Reprise signale une couleur manquante pour
  l'étape en cours ou la suivante.
- Alerte « pièce non peinte » **en arrivant sur une étape** ; choix « elle est peinte » ou « à peindre ».

## Notice : saisie guidée (brique 7 révisée le 06/12/2026, détail : `docs/specs_lecture_auto.md`)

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
- **Peinture avant ou après montage** (lot 6 d'ergonomie, Eric, 09/12/2026) : choix par couleur dans le
  sélecteur de la pose (lignes « Quand peindre » sous la grille, « Avant » par défaut, menu « fin de l'étape N »
  pour reporter plus loin) et sur les marques de couleur ; raccourci « Toute l'étape après montage » dans le
  panneau de l'écran Pastilles (pas dans l'en-tête, déjà plein). Donnée : `paintAfterStepId` sur
  `PlacementColours` et `ColourMarks` (une étape, pas une zone, recréée au recadrage ; sans clé étrangère, une
  étape disparue se lit « étape de la pose ») ; supprimer l'étape cible remet ses reports sur l'étape de la pose.
  Marques reportées **sans case** « peinte ». Établi en trois temps (avant / à assembler / après assemblage). Sans
  effet sur les achats ni les variantes.
- **Décalcomanies ignorées en V1**.
- **Pages vérifiées et export** : écran Repères (depuis l'onglet Notice) + export `.zip` YOLO
  (`archive`, `share_plus`). Nouvelle 7e : une page est vérifiée quand toutes ses étapes le sont, boîtes tirées
  des zones, marques, poses et repères du tableau ; l'écran Repères ne sert plus qu'aux repères que la pose
  ne couvre pas.
- **Écran Apprentissage, écran Repères supprimé** (lot 2 d'ergonomie, 09/12/2026) : l'export se lance depuis une
  entrée du rail placée tout en haut (pages prêtes par maquette et au total, notices complètes, « Exporter N pages
  (.zip) ») ; l'écran Repères et son bouton dans le panneau Annotations sont supprimés, avec les propositions de
  repères. La table `PageMarkers` et `ManualPages.verifiedAt` sont **gardées sans migration** (`schemaVersion`
  25) : la base d'Eric contient 84 repères tracés à la main (Audi, pages 2 et 3) que la saisie ne couvre pas ;
  ils restent exportés, en lecture seule. Une page de tableau seul est prête quand le tableau n'a plus de ligne à
  vérifier. Une maquette compte ses pages qui ont des étapes ou un tableau (couverture et décalcomanies exclues) ;
  sa notice est complète quand elle a des étapes et que toutes ces pages sont prêtes.
- Pièce imprimée deux fois dans une étape (A7 gauche et droite) : une seule pose, plus un autre repère par
  impression (choix A d'Eric, 08/12/2026).
- La brique 7 est terminée **avant** la brique 8.

## Variantes de schéma (détail : `docs/specs_variantes.md`)

- Une variante n'enregistre que des **écarts** par rapport à l'original : **remplacer** une pastille ou
  **scinder** (dans la V1). 4 variantes au plus. Un seul **schéma actif** (`Kits.activeVariantId`, null =
  original) affiché partout, sans rappel de l'ancien code.
- Une seule fonction `resolveScheme(kitId, variantId?)` pour tout écran qui montre une couleur ; la brique 8
  l'utilise déjà (original seulement au début).
- À confirmer au début de la 9a : `baseScheme` (variante partant d'un schéma A/B/C), variante = couleur demandée,
  pastilles scindées numérotées 5a, 5b.

## Après la V1

Technique de peinture, peindre une pièce que la notice ne peint pas, scan des codes-barres (pot et boîte ;
`mobile_scanner` refusé pour l'instant).

## Design

- Orange réservé aux actions et à la sélection (puis : une sélection se marque en encre, plus en orange) ; cases
  « peinte » en vert ; pastilles posées décalées avec un trait vers la pièce ; code à côté des pastilles.
- Style de composants « Nuancier » choisi par Eric le 07/12/2026, adopté pour **toute l'appli** ; **écran Stock =
  écran de référence** (validé le 07/12/2026). Thème Material aligné (lot 0). Migration par lots (1 Catalogue et
  ajout au stock, 2 Maquettes, 3 Préparation, 4 Établi), apparence seulement, **terminée le 07/12/2026** (charte :
  `docs/screens.md`). Hors lots : `placement_screen` et ses dialogues (après la 7d-2), `shopping_screen` (refait
  en 8.3 directement dans ce style, `StatusTone.ordered`).
- **Version en bas du rail** (lot 2, 09/12/2026) : « v1.0.0 · N » et la date du build, sans nouvelle dépendance.
  `lib/core/app_info.dart` (`appBuild` augmenté de 1 à chaque lot livré, reporté dans `pubspec.yaml`) ; date par
  `--dart-define=BUILD_DATE` (« dev » si absente), écrite avant chaque lancement VS Code par la tâche « build
  date » (`.vscode/tasks.json` → `.dart_tool/build_info.json`, lu par `launch.json`).

## Historique du plan (ordre décidé le 06/12/2026, brique 7 révisée)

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
| 7c | Déclaration des pièces ; retrait de la lecture près des pièces et du plan | validée le 06/12/2026 |
| 7d | Pose guidée : 7d-1 modèle des poses à plusieurs couleurs, 7d-2 outils Pastille et Pièce | validée le 08/12/2026 |
| 7e | Pages vérifiées et export YOLO adapté à la saisie guidée | validée le 08/12/2026 |
| 8 | 8.1 stock (pots fermés / ouverts) et consommables, 8.2 besoins (`KitExtraNeeds`) | 8.1 et 8.2 validées (8.2 le 08/12/2026) ; 8.3 faite le 08/12/2026, à valider |

- 7d : Eric trouve l'ergonomie « un peu bizarre », gardée pour l'instant, à revoir plus tard. Retour d'Eric
  (06/12/2026) : les pastilles posées masquent trop la page scannée et l'empêchent de repérer toutes les couleurs
  (pastilles plus petites ou translucides, masquables).
- Ergonomie lot 3 (09/12/2026) : pastilles posées de taille fixe à l'écran quand on zoome (ancre sur la page,
  contre-échelle 1/zoom) ; cadres des marques de couleur à l'échelle de la page. Eric garde la taille fixe telle
  quelle (pas de compromis qui les laisse grossir un peu).

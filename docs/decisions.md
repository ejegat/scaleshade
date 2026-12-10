# ScaleShade — décisions prises avec Eric

Détail et dates des décisions résumées dans `CLAUDE.md`. Ne pas rediscuter sans Eric. Ajouter les nouvelles
décisions ici (datées), et ne remonter dans `CLAUDE.md` que la règle courte. Avancement des briques : `CLAUDE.md`.

## Peintures et achats

- Marques du catalogue : Vallejo, Tamiya, Humbrol, Mr. Color (marque « Mr. Hobby », codes `C28`), et depuis le
  10/12/2026 Revell Email Color (catalogue complet ci-dessous). Un code Revell (nombre seul) n'est jamais lié à une
  autre marque.
- **Catalogue complet** (10/12/2026, migration 29) : `assets/data/paints_catalog.json` (2 115 peintures Tamiya,
  Vallejo, Mr. Hobby, Revell ; format `docs/catalogue.md`) importé sans rien modifier d'existant ; les peintures
  de départ supprimées reviennent (accepté par Eric) ; 70.882, 70.887, 70.889, 70.894 et C28 prennent les noms du
  fichier. `finish` et `refs` restent dans le fichier : la future table `paint_standard_refs` pourra se remplir
  avec `refs` (189 peintures, FS / RAL / RLM / BS / ANA).
- Correspondances : tables des fabricants + tableaux de la communauté, **sans** références pivot (FS/RAL/RLM).
  En V1 pour l'instant : correspondances perso + « teintes voisines en stock » (aperçu indicatif). Source et
  format d'import des tables : chantier à part, non décidé. Les équivalences citées dans les specs sont illustratives.
- Le stock garde une entrée par article (peinture ou consommable) avec le nombre de pots, en sous-total fermés
  et ouverts (Eric, 06/12/2026). À 0 pot la ligne reste (« vide »).
- Entrée en stock : un écran par ajout (nombre de pots fermés et ouverts, ou un consommable nommé), « Suivant »
  et « Terminé ». Écran Stock : − / + pour les fermés et les ouverts, total. Ouverture d'un pot toujours
  manuelle : « Pot ouvert » = un fermé devient ouvert ; « Pot terminé » = un ouvert de moins (un fermé sinon).
- **Brique 8** (plan validé le 06/12/2026) : plus de couleurs habituelles ni de « Racheter ? » ; **consommables
  dans la V1** (libellé libre). La liste d'achats n'est pas stockée : besoins (`resolveScheme` des maquettes en
  préparation ou en cours + besoins ajoutés à la main) moins le stock. Un article est à acheter s'il est requis et
  absent ou à 0 pot. Marques d'achat pour « Commandé » et les articles libres ; « Reçu » ajoute des pots fermés
  (nombre choisi). « Je ne trouve pas » → « Choisir » commande l'équivalent à la place ; à « Reçu », il devient la
  peinture choisie des pastilles. Mélanges jamais comptés manquants.
- Liste d'achats partagée par le menu Android (PDF/Markdown), équivalents écrits sous chaque ligne ; « Je ne
  trouve pas » sur la tablette. Équivalents = correspondances perso, puis teintes voisines du catalogue dans
  les autres marques (« teinte voisine », indicatif).
- **Mélanges** (Revell J = 50 % 302 + 50 % 378) : une pastille, code « 302 + 378 (50/50) », sans peinture liée,
  sans lien avec le stock en V1. Deux couches : « 99 puis 731 ».
- Besoins (8.2) : un ajout à la main sur une peinture de la palette rejoint sa ligne (choix d'Eric, 08/12/2026).
- **Écran « Commandé » séparé de la liste d'achats** (ergonomie lot 5, 09/12/2026) : entrée du rail juste sous
  « Achats », chiffre des articles en attente sur l'icône (masqué à 0). Articles regroupés par date de commande ;
  « Reçu » ouvre la réception sur la ligne même (compteur des pots fermés, « Mettre en stock », « Annuler »), sans
  dialogue ; « Tout réceptionner » l'ouvre sur toute la commande (1 pot fermé par ligne, ajustable, ligne
  retirable si pas arrivée), puis un seul « Mettre en stock ». La liste d'achats n'a plus de section
  « Commandé » ; l'export (PDF/Markdown) ne contient **que les articles à acheter**.

## Parcours de préparation (détail : `docs/specs.md`, parcours 1)

- 4 statuts : pas commencée → **en préparation** → en cours → terminée.
- Ordre : notice → tableau des couleurs → pièces → étapes → pastilles et poses → palette et bilan →
  **« Lancer la maquette »**.
- Onglet **Pièces** (7c) : par grappe (nom, nb de pièces, exemplaires → A1 à A30 créées) ou numéro simple (1 à N,
  Revell), choisi par maquette (`Kits.partNumbering`).
- « Lancer la maquette » : couleurs manquantes du schéma actif avec la première étape où elles servent, envoi en
  liste d'achats, **sans bloquer** ; passe la maquette en cours. L'établi (« À prévoir », lot 10) signale les couleurs manquantes pour
  l'étape en cours ou la suivante, sur une ligne.
- Alerte « pièce non peinte » **en arrivant sur une étape** ; choix « elle est peinte » ou « à peindre ».

## Notice : saisie guidée (brique 7, détail : `docs/specs_lecture_auto.md`)

- La pose automatique des couleurs près des pièces est **abandonnée** (moins de 10 % de détections justes,
  06/12/2026). On garde la 7a (numéros d'étape, zones proposées) et la 7b (tableau des couleurs → pastilles). La
  lecture près des pièces, le plan des pièces (zones de grappes) et les profils de notice avec calibrage sont
  retirés (historique git).
- Revell : couleur = **lettre** dans un drapeau ; tableau lettre → code (dernier nombre de la 1re ligne du
  bloc). Étapes : chiffre détouré dans un cadre. Pièces Revell en numéro simple (« 13 » et non « B13 »).
- **Pose guidée (7d)** : une pose = une pièce dans une étape, avec une ou plusieurs couleurs (`PlacementColours`,
  « peinte » par couleur) ; marques de couleur `ColourMarks` ; « Étape vérifiée » (`StepZones.isVerified`, un seul
  bouton pour une étape sur deux pages). Poses et marques rattachées à `stepId` + `pageId`, pas à la zone (recréée
  au recadrage). Pièce imprimée deux fois dans une étape (A7 gauche et droite) : une seule pose, plus un repère par
  impression (choix A, 08/12/2026).
- **Peinture avant ou après montage** (lot 6, 09/12/2026) : choix par couleur dans le sélecteur de la pose (lignes
  « Quand peindre » sous la grille, « Avant » par défaut, menu « fin de l'étape N » pour reporter plus loin) et sur
  les marques de couleur ; raccourci « Toute l'étape après montage » dans le panneau de l'écran Pastilles (pas dans
  l'en-tête, déjà plein). Donnée : `paintAfterStepId` sur `PlacementColours` et `ColourMarks` (une étape, sans clé
  étrangère : une étape disparue se lit « étape de la pose ») ; supprimer l'étape cible remet ses reports sur
  l'étape de la pose ; fusionner les reporte sur l'étape gardée. Marques reportées **sans case** « peinte ». Établi
  en trois temps (avant / à assembler / après assemblage). Sans effet sur les achats ni les variantes.
- **Notes pendant la pose** (lot 4, 09/12/2026) : outils « Peinture | Pièce | Notes » (« Pastille » renommé
  « Peinture ») ; avec Notes le stylet dessine, le doigt zoome ; barre de notes posée sur la page en haut à gauche
  (option B) ; même calque d'annotations par page de notice. L'onglet Notice ne sert plus qu'aux pages (notes en
  lecture seule) ; à l'établi, notes visibles et modifiables (bouton « Notes » dans l'en-tête) ; interrupteurs
  « Pastilles » et « Mes notes » ; traits d'épaisseur fixe à l'écran, quel que soit le zoom.
- **Décalcomanies ignorées en V1**.
- **Export d'apprentissage** (7e, révisé au lot 2 le 09/12/2026) : export `.zip` YOLO (`archive`, `share_plus`)
  depuis l'écran Apprentissage, entrée du rail tout en haut (pages prêtes par maquette et au total, notices
  complètes, « Exporter N pages (.zip) »). Une page est prête quand toutes ses étapes sont vérifiées ; une page de
  tableau seul, quand le tableau n'a plus de ligne à vérifier. Une maquette compte ses pages qui ont des étapes ou
  un tableau ; sa notice est complète quand toutes ces pages sont prêtes. L'écran Repères est supprimé ; la table
  `PageMarkers` et `ManualPages.verifiedAt` sont **gardées sans migration** (84 repères tracés à la main sur
  l'Audi, pages 2 et 3, toujours exportés en lecture seule).

## Sous-ensembles et planning (lots 7 et 8 d'ergonomie, décidés le 09/12/2026 ; lots 7 et 8 validés le 10/12/2026)

- Les **renvois d'étape** imprimés sur la notice se saisissent à la pose (outil « Étape ») ; rien n'est deviné.
- **Structure déduite des renvois** (règle revue avec Eric le 10/12/2026 sur la Shelby : Revell imprime un renvoi
  sur chaque étape qui assemble, sans case « Sous-ensemble à part ») : un renvoi dit que l'étape reprend l'étape
  citée ; un renvoi vers l'étape juste avant continue la chaîne. Une étape continue le dernier assemblage resté
  ouvert, **sauf s'il est repris par un renvoi plus loin** : elle part alors de pièces libres (4 reprise à 6, donc
  5 démarre à part). La case « Sous-ensemble à part » fait toujours démarrer à part (notices Platz, où l'étape
  d'avant n'est reprise nulle part) ; un sous-ensemble ainsi commencé et jamais repris reste la suite de l'étape
  précédente. Une étape qui ne fait que reprendre continue celle commencée le plus tôt, les autres sont des
  sous-ensembles qu'elle reprend. Un sous-ensemble peut être **repris par plusieurs étapes** (les quatre roues de
  l'étape 16, montées à l'avant à 21 et à l'arrière à 22) : une flèche vers chacune, monté avant la première.
  Un sous-ensemble se monte n'importe où avant l'étape qui le reprend.
- Planning de l'écran 8 en **arbre de montage** (pas de grille couleurs × étapes), défilement horizontal (notices
  de 20 à 40 étapes) ; **ordre de montage personnel** par déplacement d'un sous-ensemble en bloc, numéros de notice
  gardés, établi qui suit cet ordre.
- **Séances par couleur**, sans dates ni temps de séchage, **une maquette à la fois**.
- **Étapes terminées dans le désordre** (Eric, 10/12/2026) : une étape avancée peut être montée et validée avant
  des étapes de plus petit numéro (la 8 avant la 4). L'avancement se lit étape par étape ; une couleur « après
  montage » se débloque quand son étape cible est terminée, pas quand l'établi l'atteint dans l'ordre. Valider une
  étape dont dépendent des étapes non terminées : signalé, proposé, jamais bloqué.
- **Lot 8, choix du plan (10/12/2026)** : deux sous-lots, 8a (arbre, panneau de l'étape, « Marquer terminée »
  dans le désordre, ordre personnel, établi qui suit cet ordre) et 8b (filtre par couleur, séance, état « après
  l'étape N »). Ordre personnel : `BuildSteps.mountAfterStepId` (version 28) sur la **première étape d'un
  sous-ensemble** seulement, « monté juste après l'étape X », vide = ordre de la notice, sans clé étrangère ; une
  place devenue impossible ou égale à celle de la notice se lit « ordre de la notice » ; supprimer l'étape X vide
  le champ, une fusion le passe sur l'étape gardée, décocher la case le vide. Places proposées : les étapes de la
  chaîne qui reprend le sous-ensemble, avant elle, à partir de l'étape en cours (place de la notice marquée
  « notice »). Étape en cours = première non terminée dans l'ordre personnel ; « Étape terminée » mène à la
  suivante non terminée. « Après montage » : disponible dès que l'étape cible est terminée ; bloquant à l'arrivée
  seulement sur une étape montée sur elle. Garde-fou à « Marquer terminée » et « Étape terminée » : « L'étape 8
  se monte sur les étapes 6 et 7, pas encore terminées », Annuler / Seulement l'étape 8 / Terminer 6, 7 et 8,
  jamais bloquant, couleurs non cochées. Onglet Planning ouvert par défaut sur l'étape d'où l'on vient. Écran 8 :
  nouvel état « après l'étape N » (option A : gris avec icône, « Après montage (étape à terminer) »). Séance : une
  pièce cochée reste dans son groupe jusqu'à la fin ; marques sans pièce regroupées par étape, sans case.
- **Lot 10, établi refondu (10/12/2026, build 13, validé sur la tablette)** : on entre dans l'établi par le **planning** (variante A de
  `docs/screens/Etabli_lot10.dc.html` : arbre en bandeau, deux panneaux dessous ; la variante B « étapes en
  colonne » est écartée). L'ancienne Reprise (cartes Assemblage, Peinture, À faire maintenant) et l'écran 8 à
  part disparaissent : un seul écran `WorkbenchScreen`, onglets Planning / Par grappe / Par couleur / Liste.
  Choix du plan validés par Eric : **toujours rouvrir sur Planning** (vue non retenue par maquette ; gardée tant
  que l'établi est ouvert) ; bouton souligné **« Étape en cours »** au-dessus de l'arbre quand une autre étape est
  choisie ; **pas de « Cocher peinte »** dans « À prévoir » (la séance le fait, pièces sous les yeux) ; pas de
  « Voir sur la notice » (hors du lot) ; l'établi reste en plein écran, **sans le rail** (dessiné sur la
  maquette ; Eric le laisse ainsi, 10/12/2026). Couleurs manquantes regroupées sur une ligne (icône + libellé, plus de fond
  rose) ; « Pendant que la couleur est sortie » fondu dans « Pour prendre de l'avance » ; « N pièces peintes en
  avance » retiré. « Marquer la maquette terminée » devient l'action principale quand toutes les étapes sont
  faites. Retour d'une étape : l'établi choisit l'étape montrée en dernier (`openStep` rend son id, retour système
  compris) ; le bouton « Pièces peintes » de l'écran d'étape disparaît. Arbre : cases du lot 8 plus basses (52 × 52),
  lignes resserrées (74 px) ; le bandeau montre la ligne principale et **une** ligne de sous-ensembles (≈ 180 px :
  avec deux, vu sur la Shelby, les panneaux devenaient trop petits), les suivantes défilent en hauteur dans le
  bandeau (fondu en bas, « ↔ ↕ ») ; sous-ensembles en cases à tirets ; étiquette « Sous-ensemble 6–8 → repris à
  l'étape 9 » quand elle tient, sinon « 6–8 → 9 » (expliqué dans la légende), arrêtée avant la flèche. Panneau de
  l'étape : boutons à côté du titre (empilés s'ils ne tiennent pas) pour laisser la place aux couleurs.
- **Lot 7, choix du plan (10/12/2026)** : table `StepLinks` avec la page du renvoi (une étape peut tenir sur
  deux pages) et `BuildSteps.startsSubassembly` (version 27). Le numéro « ↩ 8 » se lit de l'étape reprise ; un
  renvoi dont l'étape ne vient plus avant après renumérotation est gardé « à vérifier ». Fusion : renvois sur
  l'étape gardée, renvoi vers lui-même supprimé, case de la première des deux étapes ; coupe : par le centre du
  cadre. Les marques de couleur se déplacent désormais comme les renvois (« Déplacer », demandé par Eric). Rappel à
  l'établi sans mention « pas encore terminée » (Eric : à l'établi, l'étape reprise est déjà terminée). Export
  d'apprentissage : classe `step_ref` ajoutée en 7, les classes existantes gardent leur numéro. Le repère
  « ↩ 8 » reste dans la zone de l'étape (au-dessus du cadre, sinon dessous ou à gauche) : un renvoi peut être
  imprimé à cheval sur le bord de la zone.
- **Lot 11, étapes d'assemblage sans peinture (plan validé le 10/12/2026)** : tout est calculé dans `KitProgress`,
  aucune migration. **Assemblage sans peinture** = étape non terminée dont les couleurs de pose « avant montage »
  sont toutes cochées peintes (ou absentes) et sans marque de couleur « avant montage » **sans pièce** : une
  marque n'a rien à cocher et compte « à peindre », sauf si une pièce de l'étape porte sa couleur (la marque est
  alors le repère imprimé de cette pièce, dont le moment décide ; revu avec Eric le 10/12/2026 sur la Shelby, où
  les marques des étapes 13 et 14 étaient restées « avant » alors que les pièces se peignent après montage). Pièces nues et couleurs toutes après montage s'affichent pareil. **Prêt à monter** = sans peinture
  + étapes **juste avant** terminées (celle d'où elle continue dans son fil, la fin de chaque sous-ensemble
  qu'elle reprend ; aucune pour un début de sous-ensemble) + rien d'« après l'étape N » d'une étape terminée à
  peindre avant de l'y monter (`dueOnArrival`). Seules les étapes juste avant comptent : une étape terminée dans
  le désordre (« seulement celle-ci ») suffit. Une étape terminée n'a ni repère ni place dans le filtre.
  Affichage : icône `Icons.extension` (deux pièces emboîtées) sur la case, « prêt » dans la case (« prêt à
  monter » ne tient pas en 52 px ; la légende du bandeau le dit), onglet « Assemblage seul » après « Toutes »
  (choix unique avec les couleurs), ligne en tête du panneau de l'étape, groupe « À monter sans attendre » dans
  « À prévoir » (3 étapes, sans l'étape en cours, puis « Voir les N étapes sans peinture » qui active le filtre).
  Une couleur avant montage manquante au stock n'est pas signalée dans ce lot (lot 12, « Bloquées »).
- **Lot 12, étapes bloquées par une peinture à acheter (plan validé le 10/12/2026)** : aucune migration ;
  `KitProgress` reçoit `toBuy` depuis `resolveScheme` (seule source, comme la liste d'achats). **À acheter**
  (`SwatchReview.toBuy`) = statut manquant **et** une peinture du catalogue : jamais un mélange ni deux couches, ni
  un code sans peinture (`isUnlinkedCode`, « à lier au catalogue », affiché à part, ne bloque rien ; confirmé par
  Eric). Cela corrige « À prévoir », qui comptait mélanges et codes sans peinture comme manquants. **Atteignable**
  = non terminée, étapes juste avant terminées (extrait de « prêt à monter »). **Bloquée** = atteignable et une
  couleur de `dueOnArrival` est à acheter ; une étape bloquée n'est ni « sans peinture » ni « prête ». « Commandée »
  (ligne dans « Commandé », « à la place » comprise) se décide à l'affichage : l'étape reste bloquée. Case de
  l'arbre : « ✕ 99 » (« ✕ 2 » au-delà d'une couleur), camion si tout est commandé (« manque 99 » ne tient pas en
  52 px ; accord d'Eric). Onglet « Bloquées » après « Assemblage seul » ; panneau : « Bloquée : il manque 99 (avant
  montage) · 302 commandée » et « Voir la liste d'achats » ; « À prévoir » : ce que débloque chaque achat, calculé
  sur les étapes bloquées (et non plus l'étape en cours et la suivante), trié par nombre d'étapes, 3 au plus puis
  « et N autres » qui active le filtre.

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
  écran de référence**. Passage terminé le 07/12/2026 (charte : `docs/screens.md`) ; la liste d'achats a été
  refaite directement dans ce style (8.3). Reste à passer : `placement_screen` et ses dialogues.
- Pose guidée (7d) : ergonomie jugée « un peu bizarre », gardée pour l'instant, à revoir.
- **Pastilles posées** (lot 3, 09/12/2026) : taille fixe à l'écran quand on zoome (ancre sur la page,
  contre-échelle 1/zoom) ; cadres des marques de couleur à l'échelle de la page. Eric garde la taille fixe telle
  quelle (pas de compromis qui les laisse grossir un peu).
- **Bandeaux** (lot 1, 09/12/2026) : tous disparaissent seuls au bout de 6 s, y compris ceux qui ont un bouton
  « Annuler » ; un seul utilitaire partagé ; le bandeau précédent est retiré avant d'en afficher un autre, et en
  changeant d'entrée du rail.
- **Version en bas du rail** (lot 2, 09/12/2026) : « v1.0.0 · N » et la date du build, sans nouvelle dépendance.
  `lib/core/app_info.dart` (`appBuild` augmenté de 1 à chaque lot livré, reporté dans `pubspec.yaml`) ; date par
  `--dart-define=BUILD_DATE` (« dev » si absente), écrite avant chaque lancement VS Code par la tâche « build
  date » (`.vscode/tasks.json` → `.dart_tool/build_info.json`, lu par `launch.json`).
- **Rail regroupé par famille** (lot 9, 10/12/2026, build 12, validé sur la tablette) : deux familles à petit titre gris non cliquable,
  « Maquettes » (En cours, Réserve) puis « Peintures » (Stock, Catalogue, Achats, Commandé : ce que j'ai, ce qui
  existe, ce qui manque, ce qui arrive), Apprentissage en bas au-dessus de la version ; traits fins de 1 px.
  Sélection : trait orange de 3 px à gauche, icône et libellé blancs, plus de fond arrondi. Rail fait maison
  (le `NavigationRail` de Flutter ne sait pas afficher de titres de groupe), 112 px comme la maquette ; il défile
  seulement si l'écran est trop bas. Achats et Commandé restent dans Peintures tant que la liste d'achats ne
  contient pas de maquettes.
- **Réserve et En cours** (lot 9) : pas de nouvelle donnée, l'état `KitStatus` existant suffit. Réserve =
  `notStarted` ; En cours = `preparing` et `inProgress` ; les **terminées** sont dans un onglet « Terminées »
  d'En cours (pas d'entrée de rail à part). Le bouton « + Maquette » n'est que dans la Réserve. « Stock de
  boîtes » devient « réserve » partout (étiquette « En réserve », alerte de doublon, barre « Préparer »), pour
  ne pas confondre avec le stock de peintures.

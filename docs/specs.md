# ScaleShade — Spécifications des besoins

Nov 29, 2026 · @Eric · mise à jour le 8 déc. 2026 (alignement avec le développement, briques 0 à 8.2 ; parcours de préparation revu avec Eric ; style « Nuancier » pour toute l'appli ; export d'entraînement tiré de la saisie guidée ; onglet Besoins)

Specs détaillées à part : `docs/specs_lecture_auto.md` (brique 7, lecture automatique) et
`docs/specs_variantes.md` (brique 9, variantes de schéma). Plan de développement en briques : `CLAUDE.md`.

## Contexte et cadre

ScaleShade aide à préparer et suivre la construction de maquettes : notice annotée, plan de peinture par étape, stock de peintures et correspondances entre marques.

- **Utilisateur** : Eric, maquettiste, 2 à 3 maquettes en cours en parallèle en général, sans limite imposée.
- **Support principal** : tablette Android avec stylet, en paysage. Le téléphone sert à consulter la liste d'achats.
- **Technique** : Flutter (langage Dart), développé dans VS Code. Environnement installé et vérifié (flutter doctor OK pour Android). La compilation Windows (Visual Studio) est reportée.
- **Code** : rédigé en anglais.

## Déroulé actuel d'une séance

Le manque de peinture ou d'infos se révèle tard, à l'étape 4, quand Eric compare la notice à son stock.

1. Ouvrir la boîte et sortir la notice.
2. Faire le bilan des couleurs demandées par la notice.
3. Décider de ses variantes en s'appuyant sur la notice.
4. Vérifier dans le stock ce qui est disponible et ce qui manque, puis chercher les correspondances quand la notice cite une marque absente du stock (souvent Tamiya).
5. Annoter une photocopie de la notice : couleurs choisies sur le schéma global, puis repérage de ces couleurs sur chaque pièce, à chaque étape, pour ne pas peindre en avance de phase.

## Besoins fonctionnels

Le cœur de l'appli relie la notice d'une maquette au stock de peinture, pour savoir avant de commencer quoi peindre, quand, et quoi acheter.

### Maquettes

- Une fiche par maquette, avec un statut : pas commencée, en préparation, en cours, terminée. Les maquettes pas encore commencées forment le stock de boîtes.
- Une maquette ne se lance pas dès sa création : elle passe d'abord par la préparation (décidé le 06/12/2026).
- Aucune limite au nombre de maquettes en cours, mais l'ergonomie est optimisée pour 2 à 3 en parallèle.

### Notice annotée

- Import des pages de la notice par photo, scan ou PDF. Lecture automatique du tableau des couleurs pour préremplir le bilan, sur des notices en plusieurs langues, japonais compris. Les références de peinture (codes comme XF-1 ou H12) servent de point d'appui, et Eric peut toujours corriger à la main. La lecture se fait sur l'appareil, sans connexion (reconnaissance de texte ML Kit embarquée, seule exception validée au « sans IA » le 04/12/2026), et s'adapte à chaque marque de notice par des profils (Platz / NuNu, Tamiya, Revell) : détail dans `docs/specs_lecture_auto.md`.
- Annotation au stylet sur un calque séparé, qu'on peut masquer : la notice d'origine reste intacte.

### Plan de peinture

- Une palette de la maquette, définie sur le schéma global : chaque couleur choisie devient une pastille numérotée, liée à une référence de peinture.
- Pose des pastilles sur les pièces, étape par étape.
- Alerte « à peindre avant l'étape N » : quelles pièces, dans quelle couleur, pour ne pas peindre en avance de phase. Vue par couleur : toutes les pièces d'une même teinte, toutes étapes confondues, pour les peindre en une seule session quand c'est plus simple.
- Technique de peinture (le « comment » : sous-couche, dilution, aérographe ou pinceau, masquage, ordre des couches) : **après la V1** (décidé le 06/12/2026).
- Variantes : la palette s'adapte au schéma choisi et aux choix personnels d'Eric. Jusqu'à 4 variantes par maquette à côté du schéma de la notice : remplacer une couleur pour toutes ses pièces, ou scinder (changer seulement certaines pièces), comparer, puis choisir celle de la réalisation. Détail dans `docs/specs_variantes.md` (brique 9, décidée le 05/12/2026).

### Peintures et correspondances

- Marques traitées en priorité : Vallejo et Tamiya surtout, Humbrol de temps en temps. Le stock n'est pas limité à ces marques : Eric peut en ajouter d'autres, avec leurs références.
- Catalogue de départ : Vallejo, Tamiya, Humbrol, plus Mr. Color (marque « Mr. Hobby », ajoutée le 04/12/2026 car citée par les notices japonaises). Revell Email Color sera ajoutée lors d'une reconstruction du catalogue après la brique 7 ; d'ici là, une couleur Revell lue sur une notice garde son code sans peinture liée.
- Pour chaque référence : nombre de pots (souvent 1 ou 2 d'avance sur les couleurs habituelles), et pour chaque pot : ouvert ou non.
- Correspondances entre marques, surtout depuis Tamiya (souvent citée dans les notices) vers les marques du stock, avec un niveau de confiance : exacte, proche ou approchante. Sources combinées : tables des fabricants et tableaux de la communauté.
- Possibilité d'enregistrer ses propres correspondances validées.

### Bilan couleurs et achats

- Comparaison de la palette d'une maquette avec le stock, en trois résultats : disponible, remplaçable par une teinte équivalente, manquant.
- Liste d'achats **calculée** : besoins des maquettes en préparation ou en cours moins le stock (modèle revu le
  06/12/2026, voir « Stock, besoins et liste d'achats »), consultable sur la tablette pour les achats en ligne.
- Export de la liste en PDF ou en Markdown, pour la récupérer sur le téléphone en magasin, envoyée par le menu de partage Android.

### Consommables

- Mastic, apprêt, vernis et autres consommables : dans le stock, nommés librement (sans fiche au catalogue), avec
  des pots comptés comme les peintures (fermés, ouverts). Repris dans la V1 le 06/12/2026 (brique 8).
- Un consommable que la notice ne donne pas s'ajoute à la main aux besoins d'une maquette.

### Suivi d'avancement

- Enregistrement de l'avancement de chaque maquette, pour reprendre le travail sans effort : étape en cours, étapes terminées, pièces déjà peintes. Une pièce peinte en avance de phase est cochée et sort des alertes des étapes suivantes.
- Tableau des pièces peintes, consultable de deux façons : dans l'avancement (liste des pièces, peintes ou non, avec leur couleur) ou dans une vue des grappes, où chaque grappe montre ses pièces déjà peintes et celles qui restent.
- À l'ouverture d'une maquette, reprise directe là où Eric s'est arrêté, avec ce qui reste à peindre avant l'étape suivante.
- Export de l'avancement par la suite (forme exacte à préciser).

## Parcours 1 — Nouvelle maquette, préparation et lancement

Revu avec Eric le 06/12/2026. La fiche naît à l'achat, avant l'ouverture de la boîte. La préparation commence
quand Eric décide de préparer la maquette ; elle se termine par « Lancer la maquette », qui fait le point sur les
peintures manquantes. Une maquette ne peut pas être lancée sans être passée par la préparation.

### À l'achat (statut « pas commencée »)

1. Bouton « + Maquette », puis photo de la boîte. Le scan du code-barres de la boîte est reporté (package caméra refusé pour l'instant) ; le champ code-barres existe et se saisit à la main.
2. Saisie de la marque, de la référence, du nom et de l'échelle. Statut : pas commencée (la maquette rejoint le stock de boîtes).
3. Proposition : alerte si la référence est déjà dans le stock de boîtes.

### Préparation (statut « en préparation »)

4. « Préparer la maquette » depuis la fiche : la maquette passe **en préparation**.
5. Import de la notice : photos page par page ou PDF, recadrage et redressement automatiques, pages réordonnables.
6. **Couleurs** : Eric choisit la page du tableau des couleurs et le format de notice ; l'appli lit le tableau, Eric valide ou corrige. Chaque ligne validée devient une pastille : la palette existe dès cette étape.
7. **Pièces** (brique 7c, revu le 06/12/2026) : Eric déclare les pièces de la boîte, une fois par maquette, selon sa numérotation. **Par grappe** : il ajoute les grappes une par une (la lettre imprimée `A`, `B`… ou un nom libre, le nombre de pièces, le nombre d'exemplaires) et les pièces `A1` à `A30` sont créées d'office. **Numéro simple** (Revell) : il saisit le nombre total de pièces et les pièces `1` à `94` sont créées ; des grappes restent possibles, facultatives. Une pièce peut être ajoutée, marquée inutilisée ou retirée à la main. Le plan des pièces (zones de grappes, lecture des numéros) est abandonné.
8. **Étapes et couleurs des pièces** : l'appli repère les numéros d'étape imprimés et propose des zones rectangulaires, sans IA ni connexion ; Eric corrige au stylet (déplacer ou redimensionner une zone, en tracer une, fusionner ou couper des étapes ; une étape peut s'étendre sur deux pages). Puis Eric pose, étape par étape, les marques de couleur et les pièces avec leurs couleurs (saisie guidée, brique 7d : `docs/specs_lecture_auto.md` §5), et termine chaque étape par « Étape vérifiée ». La pose automatique d'après les codes près des pièces est abandonnée (06/12/2026).
   - Une pièce touchée sur son repère imprimé (« C12 ») reçoit la boîte de ce repère, trouvée par l'appli autour du point touché (brique 7e, 08/12/2026). Une pièce imprimée plusieurs fois dans l'étape (A7 gauche et droite) garde **une seule pose** (couleurs, « peinte ») et reçoit un **repère de plus** par impression (choix d'Eric, 08/12/2026).
   - Ces saisies servent aussi à l'**export d'entraînement** du futur détecteur : une page est prête quand toutes ses étapes sont vérifiées et que tout y est encadré (marques de couleur, repères des pièces, numéros d'étape), ou quand Eric l'a vérifiée à la main dans l'écran Repères (toujours le cas d'une page de tableau seul). L'écran Repères montre les boîtes de la saisie et complète ce qu'elle ne couvre pas.
9. **Besoins** (onglet « 8 Besoins », brique 8.2) : tout ce que la maquette demande, tiré de la palette du schéma actif (une ligne par peinture, avec ses couleurs et le nombre de pièces à peindre), plus ce qu'Eric ajoute à la main ; détail au parcours 4.
10. **Schéma** : choix du schéma de décoration de la notice (A, B, C…), seules ses couleurs restent. Eric le garde tel quel, ou crée des variantes, les compare et en choisit une pour la réalisation (`docs/specs_variantes.md`). Pour chaque couleur du schéma choisi, l'appli propose la même référence si elle est en stock, sinon un équivalent avec son niveau de confiance, sinon « manquante » ; Eric peut changer le pot proposé.
11. **Bilan** : résumé du type « 12 couleurs : 8 en stock, 2 équivalents, 2 manquantes », sur le schéma choisi.

### Lancement

11. Bouton **« Lancer la maquette »** : l'appli montre les couleurs manquantes du schéma choisi, avec pour chacune **la première étape où elle sert**, et propose de les envoyer dans la liste d'achats. **Non bloquant** : une maquette se monte sur la durée, les peintures peuvent s'acheter en cours de route. La maquette passe **en cours**.

### En cours de montage

- Les variantes sont surtout décidées pendant la préparation, mais la palette reste modifiable à tout moment.
- Changer la peinture d'une pastille met à jour toutes les pièces qui la portent et refait le bilan.
- Une fois la variante choisie pour la réalisation, la notice, les étapes, le bilan et les achats n'affichent qu'elle.

## Parcours 2 — Reprise à l'établi

L'avancement suit deux fils en parallèle, l'assemblage et la peinture, et l'écran de reprise montre les deux avant de dire quoi enchaîner.

### Écran « Reprise » de la maquette

- **Assemblage** : étape en cours sur le total (ex. étape 7 sur 24), barre de progression, accès direct à la page de la notice de cette étape avec ses pastilles.
- **Peinture** : pièces peintes sur le total, détail par pastille (ex. couleur B : 9 sur 14), pièces peintes en avance de phase repérées à part.
- **Manquants** : une couleur du schéma actif encore absente du stock et nécessaire à l'étape en cours ou à la suivante est signalée, avec un accès à la liste d'achats (décidé le 06/12/2026).
- **À faire maintenant** : d'abord les pièces de l'étape en cours pas encore peintes (bloquant), puis une suggestion pour les autres pièces des étapes à venir qui utilisent une couleur déjà sortie.
- Accès en un clic au tableau des pièces peintes et à la vue des grappes.

### Règles

- Une pièce peut recevoir plusieurs couleurs, et chaque couleur a deux états : peinte ou non peinte. La pièce est peinte quand toutes ses couleurs le sont. L'apprêt, fait en général en une fois au début, n'est pas suivi pièce par pièce.
- Les couleurs des pièces se cochent une par une.
- En arrivant sur une étape, avant de commencer l'assemblage, une alerte s'affiche si une de ses pièces n'est pas marquée peinte. Elle propose deux choix pour chaque pièce : « elle est peinte » (oubli de cocher, la pièce passe en peinte) ou « à peindre » (oubli de peinture, la pièce reste dans À faire maintenant).
- Aucune alerte au moment de valider une étape terminée.

## Parcours 3 — Gestion du stock

Revu le 06/12/2026 (brique 8) : **une entrée par peinture ou consommable**, avec le **nombre total de pots**
et, en sous-total, les pots **fermés** et **ouverts**. À 0 pot, la ligne reste dans le stock, marquée « vide ».
Plus de couleurs habituelles ni de « Racheter ? » : la liste d'achats se calcule.

### Entrer en stock (achat et initialisation)

1. Depuis l'écran Stock, bouton « Ajouter ».
2. Un écran par ajout : marque et gamme, puis recherche de la référence par code ou par nom (avec aperçu de la
   teinte), puis le nombre de pots fermés (1 par défaut) et ouverts à ajouter. Un bouton « Ajouter un
   consommable » le nomme librement (1 pot fermé).
3. Deux boutons : « Suivant » enregistre et ouvre l'ajout suivant, « Terminé » enregistre et revient au stock.
   La marque et la gamme restent pré-sélectionnées d'un ajout à l'autre.
4. Une peinture déjà en stock garde sa ligne : les pots ajoutés s'additionnent.
5. Proposition reportée : scan du code-barres du pot pour remplir la référence (demande un package caméra, à
   proposer plus tard).

### Écran Stock

- Liste filtrable : recherche, peintures ou consommables, marque, pots (avec fermés, avec ouverts, vides).
- Chaque ligne : pots fermés et pots ouverts, chacun avec − et +, et le total (« vide » à 0). Une ligne se
  retire (avec « Annuler »).

### À l'établi

- Depuis une pastille de la palette (écran de reprise ou étape), deux actions : « Pot ouvert » (un pot fermé
  devient ouvert ; sans pot fermé, un pot ouvert est ajouté) et « Pot terminé » (un pot ouvert de moins, ou un
  fermé s'il n'y en a pas d'ouvert).
- L'ouverture d'un pot est toujours déclarée à la main, jamais automatiquement.
- Un article à 0 pot dont une maquette en préparation ou en cours a besoin passe de lui-même dans la liste
  d'achats ; l'appli le dit en une ligne.

### Effets automatiques

- Une couleur à 0 pot repasse en « manquante » dans le bilan des maquettes concernées.
- Le catalogue de référence par marque (codes, noms, teintes) est la même base que celle des correspondances.

## Parcours 4 — Achats

Modèle revu avec Eric le 06/12/2026 (brique 8) : la liste d'achats **n'est pas stockée**, c'est un calcul
« besoins − stock ».

### Stock, besoins et liste d'achats

1. **Stock** (ce qu'Eric a) : une entrée par peinture ou consommable, pots fermés et ouverts (parcours 3).
2. **Besoins** (ce que chaque maquette demande), visibles dans l'onglet « Besoins » de la maquette :
   - **déduits**, jamais stockés : pour chaque pastille du schéma actif (`resolveScheme`), la peinture choisie
     ou proposée (pot en stock, équivalent en stock, à défaut la peinture demandée par la notice). Deux
     pastilles sur la même peinture font un seul besoin ;
   - les **mélanges** (« 302 + 378 (50/50) ») sont affichés pour information, jamais comptés manquants ; un code
     sans peinture liée est signalé « à relier au catalogue » ;
   - **ajoutés à la main** : ce que la notice ne donne pas (apprêt, vernis, mastic, teinte ajoutée), une peinture
     du catalogue ou un consommable (choisi dans le stock ou nommé librement), avec une note facultative. Une
     peinture ajoutée qui est déjà dans la palette rejoint sa ligne (« couleur 3 · ajouté : vernis final ») ; un
     consommable est rapproché du stock par son nom, sans tenir compte des majuscules ni des accents (décidé le
     08/12/2026). Un ajout se retire, avec « Annuler » ;
   - l'onglet montre aussi l'état de stock de chaque ligne (filtres Tous, À acheter, En stock) et un résumé.
3. **Liste d'achats** (calcul) :
   - seules les maquettes **en préparation** et **en cours** comptent ;
   - un article est **à acheter** s'il est requis et absent du stock, ou présent à 0 pot. Une ligne à 0 pot
     dont aucune maquette n'a besoin reste dans le stock sans aller dans la liste ;
   - une ligne par article, avec les maquettes concernées et le nombre de pièces pour chacune. La même peinture
     sur plusieurs maquettes fait une seule ligne (un pot suffit) ;
   - ce qui ne se déduit pas est noté à part : **commandé** (l'article quitte « À acheter » pour la section
     « Commandé », même s'il n'est plus nécessaire) et **articles libres** sans maquette ;
   - **« Reçu »** ajoute les pots reçus (fermés, nombre choisi) et efface la marque. Un article qui entre en stock autrement
     quitte aussi la liste.

### Déroulé

1. Écran Achats sur la tablette : sections « À acheter » et « Commandé », filtre par maquette, actions
   « Commandé », « Reçu », « Ajouter un article libre », « Exporter ».
2. Envoi vers le téléphone par le menu de partage Android, en PDF ou en Markdown : Bluetooth ou mail, au choix.
3. Achats en magasin ou en ligne.
4. Au retour, « Reçu » sur les articles commandés, ou l'écran « Entrer en stock » habituel pour ce qui a été
   acheté en magasin (y compris une nuance différente de celle de la liste).

## Parcours 5 — Correspondances pendant les achats

En magasin, les équivalents sont déjà écrits dans la liste envoyée au téléphone ; pour les achats en ligne, un bouton « Je ne trouve pas » sur la tablette cherche les correspondances dans les marques disponibles.

### En magasin (liste sur le téléphone)

- Chaque ligne affiche la référence demandée, puis en dessous les équivalents dans les autres marques avec leur niveau de confiance (ex. Tamiya XF-62 → Vallejo 70.887 proche, Humbrol 155 approchante).
- Le fichier PDF ou Markdown fonctionne sans l'appli ni connexion.

### Achats en ligne (tablette)

1. Eric ouvre la liste d'achats sur la tablette.
2. Sur une ligne introuvable sur le site, il appuie sur « Je ne trouve pas ».
3. Il coche les marques disponibles sur le site.
4. L'appli affiche les correspondances dans ces marques, avec leur niveau de confiance.
5. Eric choisit un équivalent : il passe en **commandé à la place** de la référence demandée (« Vallejo 70.887 à
   la place de XF-64 »). À « Reçu », l'équivalent entre en stock et devient la peinture choisie des pastilles
   concernées (décidé le 06/12/2026).

Plus tard : ScaleShade sur le téléphone avec le même bouton en magasin, ce qui demanderait une synchronisation entre tablette et téléphone.

## Modèle de données (V0, complété pendant le développement)

Onze objets en trois familles (V0 ; stock et achats revus le 06/12/2026, voir après le tableau) : le catalogue des peintures qui existent, le stock et les achats d'Eric, et ses maquettes ; la pose relie une pièce, une étape et une pastille, et porte l'état « peinte ». Des objets se sont ajoutés pendant le développement (voir après le tableau).

| Objet | Rôle | Informations principales | Liens |
| --- | --- | --- | --- |
| Marque | Fabricant de peinture | Nom | Fabrique des peintures |
| Peinture | Référence du catalogue (nuancier) | Gamme, code, nom, teinte | Une marque |
| Correspondance | Équivalence entre deux peintures | Niveau de confiance, source (fabricant, communauté, perso) | Deux peintures |
| Stock | Ce qu'Eric possède d'une peinture ou d'un consommable | Pots fermés, pots ouverts (total = somme) | Une peinture, ou un libellé (consommable) |
| Besoin ajouté | Ce que la notice ne donne pas pour une maquette | Peinture ou libellé, note | Une maquette |
| Marque d'achat | Ce que la liste ne peut pas déduire | Commandé (à la place d'une peinture) ou article libre, note | Une peinture ou un libellé |
| Maquette | Boîte achetée | Nom, marque, référence, échelle, statut, code-barres | Pages, étapes, pièces, pastilles |
| Page de notice | Page importée | Numéro, image, calque d'annotations | Une maquette |
| Étape | Étape d'assemblage | Numéro, terminée oui/non, zone(s) sur la ou les pages | Une maquette, 1 à 2 pages |
| Pièce | Pièce d'une grappe | Référence (ex. B12), grappe | Une maquette |
| Pastille | Couleur de la palette | Numéro, code de la notice, schéma | Une maquette, une peinture |
| Pose | Couleur posée sur une pièce à une étape | Position sur la page, peinte oui/non | Une étape, une pièce, une pastille |

Règles clés :

- Le catalogue est séparé du stock : l'appli connaît des peintures qu'Eric ne possède pas, ce qui permet de proposer des équivalents.
- Le stock garde une entrée par article, avec ses pots fermés et ouverts ; à 0 pot elle reste (06/12/2026).
- Les besoins d'une maquette et la liste d'achats se **calculent** (`resolveScheme`, stock, marques d'achat) ;
  seuls les besoins ajoutés à la main et les marques d'achat sont enregistrés.
- L'état « peinte » est porté par chaque pose (couleur par couleur) ; une pièce est peinte quand toutes ses poses le sont.
- Les alertes, la vue par couleur, le tableau des pièces peintes et le bilan se calculent à partir des poses et du stock.

Objets ajoutés pendant le développement :

| Objet | Rôle | Depuis |
| --- | --- | --- |
| Marque de maquette | Liste des fabricants de boîtes, modifiable (« Gérer les marques ») | brique 2 |
| Zone d'étape | Rectangle d'une étape sur une page (une zone par page couverte), proposée par la lecture ou tracée par Eric | brique 4, 7a |
| Grappe | Grappe déclarée de la boîte : lettre ou nom libre, nombre de pièces, exemplaires. Revue le 06/12/2026 (7c) : plus de zone sur le plan des pièces ; la maquette choisit sa numérotation (par grappe ou numéro simple) | brique 6, 7c |
| Lecture de page | Résultat de la lecture automatique d'une page (numéros d'étape) | brique 7a |
| Ligne du tableau des couleurs | Couleur lue sur le tableau de la notice, « à vérifier » tant qu'Eric ne l'a pas validée ; validée, elle devient une pastille | brique 7b |
| Marque de couleur | Boîte d'un repère de couleur imprimé dans une étape (sans pièce à cocher) | brique 7d |
| Couleur de pose | Une couleur d'une pièce posée, avec son état « peinte » ; une pose a une ou plusieurs couleurs | brique 7d |
| Repère de pièce | Boîte du repère imprimé d'une pièce posée (celui de la pose, plus un par autre impression dans l'étape), pour l'export d'entraînement | brique 7e |
| Repère de page | Boîte tracée à la main dans l'écran Repères (ce que la saisie ne couvre pas) | brique 7e |

Marques d'achat : faites en 8.3 (la liste d'achats se calcule, l'ancienne table des lignes d'achat est supprimée).
À venir : variantes de schéma (brique 9, voir `docs/specs_variantes.md`).

## Priorisation

Décidée avec Eric : la V1 couvre le trajet notice → palette → stock → liste d'achats **et** le plan de peinture par étape (fait en brique 6). Le découpage en briques et leur avancement sont tenus dans `CLAUDE.md`.

| Fonction | Priorité | Pourquoi |
| --- | --- | --- |
| Fiche maquette et statut | Indispensable | Socle de tout le reste |
| Stock de peintures et consommables (pots fermés et ouverts) | Indispensable | Socle du bilan couleurs |
| Correspondances entre marques | Indispensable | Problème le plus fréquent aujourd'hui |
| Palette de la maquette et bilan avec le stock | Indispensable | Répond au « qu'est-ce qui me manque » |
| Liste d'achats sur la tablette | Indispensable | Achats surtout en ligne |
| Import et annotation de la notice | Indispensable | Remplace la photocopie annotée |
| Lecture automatique de la notice (multilingue, japonais compris) | Indispensable | Préremplit le bilan couleurs, décidé pour la V1 |
| Pastilles par étape et alerte avant l'étape N | Indispensable | Plus lourd à développer, s'appuie sur la notice importée |
| Correspondances personnelles | Utile | Complète la base d'équivalences |
| Export PDF ou Markdown de la liste | Utile | Pour les achats en magasin |
| Technique de peinture (le « comment ») | Après la V1 | Décidé le 06/12/2026 |
| Variantes de schéma (remplacer, scinder, comparer) | Indispensable | Brique 9, décidée le 05/12/2026 |
| Suivi d'avancement | Indispensable | Simplifie la reprise d'une maquette |

## État et reste à faire (08/12/2026)

Validé par Eric : briques 0 à 6, 7a, 7b, parcours de préparation, **7c** (déclaration des pièces, onglet
« Pièces »), **7d** (poses à plusieurs couleurs, marques de couleur, outils Pastille et Pièce, « Étape
vérifiée » ; ergonomie jugée « un peu bizarre », gardée pour l'instant, à revoir plus tard), **7e** (export
d'entraînement tiré de la saisie guidée, repère de pièce trouvé à la pose, repères multiples d'une même pièce),
**8.1** (stock en pots fermés et ouverts, consommables) et **8.2** (onglet Besoins). Les données de stock de la
tablette sont des essais d'affichage : pas de reprise des anciens nombres de pots.

**Style « Nuancier »** (07/12/2026) : choisi par Eric pour toute l'appli, l'écran Stock servant de référence
(charte dans `docs/screens.md`). Passage fait en cinq lots, apparence seulement. La liste d'achats y est passée en 8.3. Reste à faire dans ce style :
l'écran Pastilles (`placement_screen` et ses dialogues).

Reste à faire, dans l'ordre :
1. **Brique 8** achats : **8.3** liste d'achats calculée, validée le 08/12/2026 ; **8.4** export générique faite le
   08/12/2026, à valider (document PDF ou Markdown : par marque puis consommables, maquettes concernées, équivalents
   si introuvable, « Déjà commandé » en fin de liste ; suit le filtre par maquette ; module réutilisé en 9c).
2. **Brique 9** variantes de schéma (9a, 9b, 9c).
3. **Détecteur de repères**, dès 10 à 20 notices vérifiées.
4. **Reconstruction du catalogue** avec Revell, quand Eric le décide.

## Points ouverts

- [ ] Quelles marques reviennent le plus dans les notices ?
- [x] Source des correspondances : tables des fabricants, tableaux de la communauté, références pivot (FS, RAL, RLM) ? Décidé : les tables des fabricants et les tableaux de la communauté, combinés, sans références pivot.
- [ ] Source et format d'import de ces tables de correspondances : chantier de données à part, pas encore décidé. En attendant (brique 5) : correspondances perso et « teintes voisines en stock » par distance de couleur, en aperçu indicatif.
- [x] Saisie du bilan couleurs : lecture automatique voulue (multilingue, japonais compris), dès la V1 ou plus tard ? Décidé : dès la V1.
- [ ] Suivi d'avancement : sous quelle forme (photos, étapes cochées, temps passé) et export vers quoi ? Décidé : étapes cochées et pièces peintes ; photos, temps passé et export restent à préciser.
- [x] Consommables : simple présence, comme les pots, ou quantité ? Décidé : pots comptés comme les peintures, **dans
  la V1** (brique 8, revu le 06/12/2026).
- [x] Liste d'achats : envoi vers le téléphone par partage Android, mail ou fichier ? Décidé : partage Android.
- [x] Parcours écran par écran : fait, maquettes validées le 29/11/2026 (`docs/screens.md`).
- [ ] Scan des codes-barres (boîte et pot) : reporté, à reproposer avec un package caméra.

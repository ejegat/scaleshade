# ScaleShade — Spécifications des besoins

Nov 29, 2026 · @Eric · mise à jour le 1er janv. 2027 (V1 complète : briques 0 à 10 et lots d'ergonomie 1 à 17 validés ; modèle de données et avancement tenus dans `CLAUDE.md`)

Specs détaillées à part : `docs/specs_lecture_auto.md` (brique 7, notice en saisie guidée),
`docs/specs_decalques.md` (brique 10, décalcomanies, faite avant la 9 ; validée), `docs/specs_variantes.md` (brique 9,
variantes de schéma ; validée), `docs/specs_seances.md` (planning par séances ; validé) et `docs/ergonomie.md`
(retouches après la V1). Plan de développement, avancement et modèle de données : `CLAUDE.md`.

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

- Import des pages de la notice par photo, scan ou PDF. Lecture automatique des numéros d'étape et du tableau des couleurs pour préremplir le bilan, sur des notices en plusieurs langues, japonais compris. Les références de peinture (codes comme XF-1 ou H12) servent de point d'appui, et Eric peut toujours corriger à la main. La lecture se fait sur l'appareil, sans connexion (reconnaissance de texte ML Kit embarquée, seule exception validée au « sans IA » le 04/12/2026) ; le format du tableau (Platz / NuNu, Tamiya, Revell) se choisit à la lecture. Le reste (pièces, couleurs par étape) se saisit à la main, guidé : `docs/specs_lecture_auto.md`.
- Annotation au stylet sur un calque séparé, qu'on peut masquer : la notice d'origine reste intacte. Les notes se prennent pendant la pose des pastilles et restent modifiables à l'établi.

### Plan de peinture

- Une palette de la maquette, définie sur le schéma global : chaque couleur choisie devient une pastille numérotée, liée à une référence de peinture.
- Pose des pastilles sur les pièces, étape par étape.
- Alerte « à peindre avant l'étape N » : quelles pièces, dans quelle couleur, pour ne pas peindre en avance de phase. Chaque couleur se peint avant ou après le montage de son étape. Vue par couleur : toutes les pièces d'une même teinte, toutes étapes confondues, pour les peindre en une seule session quand c'est plus simple.
- Planning (parcours 2) : séances de montage et de peinture calculées, qui regroupent chaque couleur ; arbre de montage tiré des renvois d'étape de la notice, ordre de montage personnel (un sous-ensemble se monte plus tôt), séances de peinture par couleur.
- Technique de peinture (le « comment » : sous-couche, dilution, aérographe ou pinceau, masquage, ordre des couches) : **après la V1** (décidé le 06/12/2026).
- Variantes : la palette s'adapte au schéma choisi et aux choix personnels d'Eric. Jusqu'à 4 variantes par maquette à côté du schéma de la notice : remplacer une couleur partout, la répartir en plusieurs pièce par pièce, ou retoucher une pièce ; chaque variante a ses notes, se duplique et se compare ; Eric choisit ensuite celle de la réalisation. Détail dans `docs/specs_variantes.md` (brique 9).
- Décalcomanies : planche de la boîte et planches du commerce, chaque décalque suivi (à poser, posé, abîmé) sur ses étapes et sur la page de marquage final, séances vernis / décalques. Détail dans `docs/specs_decalques.md` (brique 10).

### Peintures et correspondances

- Marques traitées en priorité : Vallejo et Tamiya surtout, Humbrol de temps en temps. Le stock n'est pas limité à ces marques : Eric peut en ajouter d'autres, avec leurs références.
- Catalogue : 2 489 peintures Vallejo, Tamiya, Mr. Color (marque « Mr. Hobby », citée par les notices japonaises), Revell Email Color et Citadel, plus les Humbrol du catalogue de départ (`docs/catalogue.md`). Un code que le catalogue ne connaît pas reste sans peinture, « à lier ».
- Pour chaque référence : nombre de pots, en sous-total fermés et ouverts (parcours 3).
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
   - Ces saisies servent aussi à l'**export d'entraînement** du futur détecteur (écran Apprentissage) : une page est prête quand toutes ses étapes sont vérifiées ; une page de tableau seul, quand le tableau n'a plus de ligne à vérifier.
9. **Besoins** (onglet « 8 Besoins », brique 8.2) : tout ce que la maquette demande, tiré de la palette du schéma actif (une ligne par peinture, avec ses couleurs et le nombre de pièces à peindre), plus ce qu'Eric ajoute à la main ; détail au parcours 4.
10. **Schéma** : choix du schéma de décoration de la notice (A, B, C…), seules ses couleurs restent. Eric le garde tel quel, ou crée des variantes, les compare et en choisit une pour la réalisation (`docs/specs_variantes.md`). Pour chaque couleur du schéma choisi, l'appli propose la même référence si elle est en stock, sinon un équivalent avec son niveau de confiance, sinon « manquante » ; Eric peut changer le pot proposé.
11. **Bilan** : résumé du type « 12 couleurs : 8 en stock, 2 équivalents, 2 manquantes », sur le schéma choisi.

### Lancement

12. Bouton **« Lancer la maquette »** : l'appli montre les couleurs manquantes du schéma choisi, avec pour chacune **la première étape où elle sert**, et propose de les envoyer dans la liste d'achats. **Non bloquant** : une maquette se monte sur la durée, les peintures peuvent s'acheter en cours de route. La maquette passe **en cours**.

### En cours de montage

- Les variantes sont surtout décidées pendant la préparation, mais la palette reste modifiable à tout moment.
- Changer la peinture d'une pastille met à jour toutes les pièces qui la portent et refait le bilan.
- Une fois la variante choisie pour la réalisation, la notice, les étapes, le bilan et les achats n'affichent qu'elle.

## Parcours 2 — À l'établi

L'avancement suit deux fils en parallèle, l'assemblage et la peinture. Une maquette en cours s'ouvre sur son
établi, au planning, qui montre les deux et dit quoi enchaîner (détail : `docs/decisions.md`, « Établi et
planning » ; écrans 5 et 5b de `docs/screens.md`).

### Établi

- **Planning par séances** (vue par défaut) : tout le montage possible, puis toute la peinture possible, et ainsi de
  suite ; chaque couleur est regroupée sans retarder le montage. Le plan se recalcule à chaque changement. L'appli
  propose de monter une étape avant de la peindre quand le plan y gagne ; Eric accepte ou refuse. Détail :
  `docs/specs_seances.md`. Deux autres vues : l'arbre par séance (qui attend quoi) et l'arbre par étape.
- **Arbre par étape** : l'arbre de montage déduit des renvois de la notice (ligne principale, sous-ensembles), dans
  l'ordre de montage personnel ; chaque étape dit si elle est terminée, en cours, sans peinture avant montage,
  prête à monter ou bloquée par une peinture à acheter. Filtres : assemblage seul, bloquées, ou une couleur.
- **Étape choisie** : sa place dans l'arbre, ses couleurs avant et après montage, ce qui la bloque, l'accès à
  la page de la notice de cette étape (« Ouvrir l'étape N »).
- **À prévoir** : ce que débloque chaque peinture à acheter, avec un accès à la liste d'achats ; ce qui est à
  peindre avant l'étape en cours ; ce qui peut se peindre en avance (séance d'une couleur) ; les étapes à monter
  sans attendre.
- **Pièces peintes** : par grappe, par couleur ou en liste, avec le détail par pastille.

### Règles

- Une pièce peut recevoir plusieurs couleurs, et chaque couleur a deux états : peinte ou non peinte. La pièce est peinte quand toutes ses couleurs le sont. L'apprêt, fait en général en une fois au début, n'est pas suivi pièce par pièce.
- Les couleurs des pièces se cochent une par une.
- En arrivant sur une étape, avant de commencer l'assemblage, une alerte s'affiche si une de ses pièces n'est pas marquée peinte. Elle propose deux choix pour chaque pièce : « elle est peinte » (oubli de cocher, la pièce passe en peinte) ou « à peindre » (oubli de peinture, la pièce reste à peindre).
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
     sans peinture liée est signalé « à lier au nuancier » ;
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
   - ce qui ne se déduit pas est noté à part : **commandé** (l'article quitte « À acheter » pour l'écran
     « Commandé », même s'il n'est plus nécessaire) et **articles libres** sans maquette ;
   - **« Reçu »** ajoute les pots reçus (fermés, nombre choisi) et efface la marque. Un article qui entre en stock autrement
     quitte aussi la liste.

### Déroulé

1. Écran Achats sur la tablette : « À acheter », filtre par maquette, actions « Commandé », « Je ne trouve pas »,
   « Ajouter un article libre », « Exporter » (seulement les articles à acheter). Écran « Commandé » à part, sous
   Achats dans le rail : articles regroupés par commande, « Reçu » par ligne ou « Tout réceptionner ».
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

## Modèle de données, priorités et avancement

Tenus à jour dans `CLAUDE.md` (tableau du modèle, plan des briques) ; tables dans
`lib/core/database/tables.dart`. La V1 couvre le trajet notice → palette → stock → liste d'achats **et** le plan
de peinture par étape ; la technique de peinture vient après la V1.

## Points ouverts

- [ ] Quelles marques reviennent le plus dans les notices ?
- [ ] Source et format d'import des tables de correspondances (fabricants et communauté, sans références pivot) :
  chantier de données à part. En attendant : correspondances perso et « teintes voisines » en aperçu indicatif.
- [ ] Suivi d'avancement : étapes cochées et pièces peintes faits ; photos, temps passé et export restent à préciser.
- [ ] Scan des codes-barres (boîte et pot) : reporté, à reproposer avec un package caméra.

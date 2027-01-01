# ScaleShade — Lot 17 : planning par séances

31/12/2026 · statut : **livré et validé par Eric le 01/01/2027** (builds 32 à 34).
Maquette retenue : **A, liste des séances et détail** (https://claude.ai/artifact/2aHpsMmaEWS8iN6TotrCRc ; copie dans
le dépôt : `docs/screens/Seances_lot17.dc.html`). La proposition B (colonnes) est écartée.

## 1. But

L'arbre ne convient pas à Eric comme vue principale du planning. La nouvelle vue regroupe au départ tout le montage
possible, puis présente des séances de peinture. De petits assemblages faits d'abord peuvent débloquer une grosse
séance d'une même couleur : le plan les cherche et les montre. L'arbre reste, en **vue secondaire**.

## 2. Avant de coder

Spec rédigée sans relire le code. À vérifier d'abord, et à signaler dans le plan :
- les dépendances déjà calculées par `assembly_tree.dart` et `kit_progress.dart` (`paintFree`, `readyToMount`,
  `blockedBy`, `unblocks`) : les réutiliser plutôt que les réécrire ;
- si `startsSubassembly` suffit pour dire qu'une étape est « indépendante de la précédente ». Si oui, pas de nouveau
  réglage ni de migration ; sinon, proposer le champ à Eric ;
- si une règle ci-dessous contredit `docs/decisions.md` : demander à Eric, ne pas trancher seul.

**Avant toute migration, copier la base et les images par `adb`** (`CLAUDE.md`) ; l'appli a sa propre sauvegarde depuis
le lot 18a. Ne jamais lancer
`flutter install`.

## 3. Découpage

Une session Claude Code par partie, validée avant la suivante.
- [x] **17a** : l'algo seul, en Dart pur, avec ses tests (§4, §5). Rien de visible.
- [x] **17b** : la vue « Séances » et la bascule vers l'arbre (§6).
- [x] **17c** : les suggestions « Monter d'abord, peindre ensuite » (§7). Build 34.

## 4. Algo (17a)

**Tâches** : monter l'étape N ; peindre une couleur (d'une pièce ou d'une marque), dans le schéma ou la variante
active. Ce qui est déjà fait compte comme acquis et sort du plan.

### 4.1 Dépendances

- Monter N attend : les étapes reprises par ses renvois ; l'étape précédente, sauf si N est indépendante (§2) ; ses
  peintures « avant montage » ; l'ordre personnel (`mountAfterStepId`), prioritaire : un sous-ensemble **reculé** attend
  l'étape choisie, un sous-ensemble **avancé** n'attend rien de plus (Eric, 01/01/2027).
- Peindre une pièce « avant montage » n'attend rien (peinte sur grappe), même pour une étape lointaine.
- Une marque sans pièce « avant montage » (peinture d'un sous-ensemble) attend les étapes que N reprend ou suit.
- Peindre « après l'étape N » attend le montage de N et **bloque l'étape qui reprend ou suit N** : on ne referme pas
  un sous-ensemble avant de l'avoir peint.
- Une marque sans pièce compte comme peinte quand elle est cochée (case ajoutée en 17b, migration 39) ou dès qu'une
  étape qui l'attendait est montée (Eric, 01/01/2027).

### 4.2 Séances

1. **Montage** : prendre toutes les étapes faisables, puis celles qu'elles débloquent, jusqu'à épuisement.
2. **Peinture** : prendre toutes les peintures possibles à ce moment.
3. Recommencer jusqu'à la fin. Une séance vide n'existe pas.
4. S'il reste des tâches mais rien de faisable (dépendances en boucle) : renvoyer les étapes en cause.

Partant du montage, on obtient le minimum d'alternances montage / peinture.

### 4.3 Regrouper chaque couleur

Chaque peinture a une séance **au plus tôt** (dès qu'elle est possible) et une **au plus tard** (juste avant la séance
de montage qui l'attend ; la dernière séance de peinture si rien ne l'attend). Entre les deux elle peut glisser.
Pour chaque couleur, choisir le moins de séances possible ; à nombre égal, la plus tôt.
**Jamais d'alternance en plus ni de montage retardé** pour grossir une séance (décision d'Eric).

### 4.4 Ordre et groupes

- **Séance de montage** : étapes groupées par la couleur qu'elles permettent de peindre ensuite, la plus grosse séance
  d'abord. Une étape liée à plusieurs couleurs va avec la plus grosse ; une étape qui n'en débloque aucune va dans
  « Autres montages ». Une étape nécessaire à une autre de la même séance va dans le même groupe ou dans un groupe placé
  avant. À égalité de pièces : du clair au foncé.
- **Séance de peinture** : deux groupes. « Pour débloquer la suite » : peintures dont la séance au plus tard est
  celle-ci. « À prendre en avance » : celles qui pourraient attendre une séance suivante. Dans chaque groupe, du clair
  au foncé. Une même couleur peut figurer dans les deux.

Le plan est recalculé à chaque changement (case, schéma, ordre personnel), jamais stocké.

## 5. Cas de test (17a)

Dans les trois cas, les étapes sont indépendantes de la précédente, sauf « suit ».

**A. Base** : 1 alu après ; 2 reprend 1 ; 3 et 4 noir après ; 5 reprend 2, 3, 4, noir avant ; 6 noir avant ; 7 blanc
après ; 8 reprend 5, 6, 7.
Attendu : montage 1, 3, 4, 7 (3 et 4 « pour le noir ») ; peinture blanc, alu, noir ; montage 2, 5, 6, 8.

**B. Couleur qui attend** : 1 alu après ; 2 reprend 1, noir après ; 3 noir après ; 4 reprend 2 et 3.
Attendu : montage 1, 3 ; peinture alu seule ; montage 2 ; peinture noir (2 et 3 ensemble) ; montage 4.

**C. Exemple de la maquette** : cas A, plus noir après sur 8 ; 9 suit 8, alu avant ; 10 suit 9, alu avant.
Attendu : montage 1, 3, 4, 7 ; peinture 1 : blanc, alu (1), noir (3 à 6), et en avance alu (9, 10) ; montage 2, 5, 6,
8 ; peinture 2 : noir (8) ; montage 9, 10.

À tester aussi : dépendances en boucle ; maquette sans peinture ; tout déjà peint ; étape montée dans le désordre ;
ordre personnel ; notice linéaire (chaque étape suit la précédente) ; changement de variante.

## 6. Vue « Séances » (17b)

Onglet Planning de l'établi, style « Nuancier », tablette en paysage.

- **Bascule « Séances | Arbre »** en haut, onglets soulignés (`FilterTabs`). « Séances » par défaut. La vue Arbre garde
  l'écran actuel (filtres, panneau de l'étape, « À prévoir ») ; chaque case indique en plus sa séance, et le panneau de
  l'étape permet de l'ouvrir.
- **À gauche, la liste** : « Montage de départ », « Peinture 1 », « Montage 2 »…, puis « Décalques ». Chaque ligne :
  icône, titre, résumé (« étapes 1, 3, 4 et 7 » ou pastilles et « 3 couleurs, 40 pièces »), état (« en cours », « 1 à
  acheter »). Séance choisie : trait orange de 3 px. À l'ouverture, la séance en cours est choisie.
- **À droite, un montage** : groupes par couleur avec le gain (« Pour le noir mat : 2 petits assemblages, puis 24
  pièces en une séance »). Par étape : case à cocher (garde-fou du lot 8 conservé), numéro, nom s'il existe, pièces,
  « Ouvrir ».
- **À droite, une peinture** : les deux groupes du §4.4. Par ligne : couleur, code, nom, étapes et pièces, état du
  stock, « Séance » (ouvre `colour_session.dart`).
- **Couleur à acheter** : signalée comme au lot 12, avec l'étape bloquée et « Achats » à la place de « Séance ». Le
  plan la garde à sa place.
- **Bouton principal, un seul** : « Ouvrir l'étape N » (première non montée) ou « Commencer par… » (première couleur en
  stock). Une séance future n'a pas de bouton, mais dit ce qu'elle attend (« Attend Peinture 1. »).
- **Décalques** : la ligne ouvre les séances décalques existantes ; leurs règles ne changent pas (brique 10).
- **États** : tout terminé ; aucune étape vérifiée ; dépendances en boucle (« Les étapes 5 et 8 s'attendent l'une
  l'autre », avec « Voir l'arbre »).
- Cibles de 44 px au moins, lisible avec un texte agrandi à 1,3 ; test de widget en 1280 × 800.

### Écarts retenus à la réalisation (Eric, 01/01/2027)

- Bascule « Séances | Arbre » au bout de la ligne des onglets, pour ne pas réduire l'arbre et ses panneaux.
- Les étapes n'ont pas de nom : la ligne donne les pièces, « reprend 2, 3 et 4 » et les couleurs après montage.
- Ce qui est coché reste à sa place jusqu'à la fermeture de l'établi ; à la réouverture, le plan repart de ce qui reste.
  Séance finie : le bouton principal devient « Passer à Peinture 1 ».
- « Montage de départ » seulement si aucune étape n'était terminée à l'ouverture ; sinon « Montage 1 ».
- Une étape déjà prête dans une séance future garde sa case et « Prêt » : un pot à acheter ne retient que ses étapes.
- Aucune étape vérifiée : un message au-dessus du plan, qui reste visible. Tout fini : « Marquer la maquette terminée ».
- **Deux arbres** (demande d'Eric après le build 32, build 33) : « Séances | Arbre par séance | Arbre par étape ». Par
  séance : une colonne par séance, une case par étape ou par couleur ; liens discrets entre séances voisines au repos ;
  toucher une case montre tout ce qu'elle attend et débloque (le reste s'estompe) avec son action en bas ; toucher un
  titre ouvre la séance. Par étape : l'arbre des lots 8 à 12, inchangé.
- Case de l'arbre par étape : « M2 » (Montage 2) ; lien « Séance : Montage 2 » dans le panneau de l'étape.

## 7. Suggestions « Monter d'abord, peindre ensuite » (17c)

- Si toutes les pièces d'une étape ou d'un sous-ensemble ont la même et unique couleur, « avant montage », proposer de
  la passer « après montage », seulement si cela avance du montage ou supprime une séance.
- Affichée au bas de la séance de montage concernée, avec le gain. Deux actions : « Monter l'étape 6 d'abord » et
  « Garder la peinture avant ».
- Accepter change le réglage « avant / après » du lot 6 ; « Annuler » le rétablit. Refuser est retenu pour cette étape
  et ce schéma (migration probable : voir §2). Rien n'est changé d'office.

### Écarts retenus à la réalisation (Eric, 01/01/2027)

- Une seule couleur, dont au moins une pièce « avant montage » : les autres peuvent déjà être « après ». Sans cela, aucune
  suggestion sur les vraies maquettes ; avec, l'étape 11 de la Shelby fait passer le plan de 7 à 5 séances.
- Jamais si une pièce est déjà peinte ou sans couleur (vitrage), s'il y a une marque sans pièce à peindre avant, ou si une
  séance s'ajoute ou une étape recule.
- Affichée dans la séance que l'étape rejoindrait ; si elle n'existe pas ou est finie, dans la suivante (au plus tard,
  celle de l'étape). Trois au plus par séance, la plus utile d'abord.
- Accepter ne change que les couleurs « avant » concernées, et dans la variante seulement si une variante est active.
- Refuser est définitif après le bandeau « Annuler » (table `kept_paints_before`, migration 40) ; le réglage à la main de
  l'écran de pose reste possible. Un sous-ensemble refusé n'empêche pas de proposer une de ses étapes.

## 8. Hors du lot

- Changer à la main l'ordre des couleurs d'une séance : plus tard, si le besoin se confirme.
- Ordre des couches sur une même pièce (base puis détail) : l'appli ne le connaît pas, le plan non plus.
- Dates, temps de séchage, plusieurs maquettes dans un même plan.

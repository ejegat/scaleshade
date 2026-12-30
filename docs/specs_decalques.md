# ScaleShade — Spec brique 10 : décalcomanies

Déc. 12, 2026 · @Eric · statut : **validée le 12/12/2026** (retouches du 13/12 après maquette : repère en
losange, planches dans le Stock) ; **10a livrée le 13/12/2026** (build 18), **10b livrée le 20/12/2026** (build 19), **10c-1 livrée le 20/12/2026** (build 20), **10c-2 livrée le 20/12/2026** (build 21), **10d-1 livrée le 20/12/2026** (build 22), **10d-2 livrée le 20/12/2026** (build 23) ; **brique complète, validée par Eric le 30/12/2026** (build 25).
**Réalisée avant la brique 9 (variantes)** ; le numéro 10 est gardé pour ne pas renuméroter la spec des variantes.

Complète `docs/specs_lecture_auto.md` (brique 7 : découpage des étapes, écran Pastilles, poses, sélecteur de
couleurs). Lève la décision « décalcomanies ignorées en V1 ». Deux copies identiques : dépôt
(`docs/specs_decalques.md`) et projet claude.ai « Application Gestion Maquette » (`specs/SPEC_decalques.md`).
Maquettes : https://claude.ai/artifact/2z2bEh2Z5CW3S8cfsE7Eny, balisage dans `docs/screens/*_decal.dc.html`.

## 1. Objectif

Suivre les décalques **un par un**, comme les pièces :

1. les poser sur la notice là où elle les montre : **dans les étapes** et sur la **page de marquage final** ;
2. les retrouver au bon moment à l'établi et dans le planning (après peinture, entre deux vernis) ;
3. cocher chaque décalque posé, signaler ceux qui sont abîmés, ne rien oublier au marquage final ;
4. gérer les **planches du commerce** dans le Stock (catégorie **Décalques**), et en utiliser une pour une maquette ;
5. faire remonter les consommables nécessaires (vernis brillant, vernis mat, assouplissant) au stock et aux achats.

## 2. Décisions (12/12/2026)

- Les décalques apparaissent **dans les étapes** et sur une **page de marquage final** ; les deux sont gérés.
- **Suivi au décalque près** : état « à poser », « posé », « abîmé ».
- **Planches du commerce** : gérées en stock ; une planche est affectée à **une seule maquette** au plus.
- **Ordre** : les décalques passent **avant les variantes**. La brique 10 ne connaît que les schémas de la notice
  (A, B, C) ; le lien avec les variantes est reporté à la brique 9 (§7).
- **Regroupement des séances décalques** : une **option**, désactivée par défaut (§5).
- **Besoins génériques** : « assouplissant » (et de même « vernis brillant », « vernis mat ») est satisfait par
  n'importe quel produit de ce type en stock (§6).
- **Décalque abîmé peint à la place** : crée un **besoin de couleur**, compté au stock et aux achats comme une
  couleur de pièce (§3.5).
- (13/12/2026) **Repère d'un décalque sur la notice : un losange** encre avec le numéro, pour ne pas le confondre
  avec les pastilles rondes.
- (13/12/2026) **Planches du commerce dans le Stock**, nouvelle catégorie **Décalques** à côté de Peintures et
  Consommables ; pas d'entrée à part dans le rail.

## 3. Modèle

### 3.1 Planches

Une **planche** = une feuille de décalques, rattachée à **une maquette au plus**.
- **Planche de la boîte** : créée d'office avec la maquette (« Planche de la boîte »), une seule par défaut ;
  d'autres possibles (certaines boîtes en ont deux).
- **Planche du commerce** : article du Stock, catégorie Décalques (marque, référence, échelle, sujet), avec un état
  « neuve | entamée | épuisée ». Elle est soit **en stock** (sans maquette, comme une maquette pas encore
  commencée), soit **affectée** à une maquette. L'affecter à une autre maquette la retire de la première, après
  confirmation si des poses existent (« 12 décalques posés sur la notice du Spitfire seront supprimés »). Sa
  propre notice de marquage s'importe comme une page de la notice (brique 3) et se marque « page de marquage »
  (§3.3).

### 3.2 Décalques et poses

Un **décalque** = un numéro sur une planche (`14`, `14a`, texte libre). Il naît à la première pose : pas de
déclaration préalable, contrairement aux pièces (les planches n'ont pas de nombre fixe et la notice ne montre que
ceux qui servent).

Une **pose de décalque** = un décalque placé dans une étape (ou sur la page de marquage), avec sa boîte sur la
notice, son schéma (A, B, C… ou « tous ») et son état. Un même numéro peut servir plusieurs fois s'il existe en
plusieurs exemplaires sur la planche (deux cocardes `3`) : chaque pose compte pour un.

Le schéma actif de la maquette (`Kits.scheme`) ne montre que ses poses et celles « tous schémas ».

### 3.3 Page de marquage final

Au découpage des étapes (7a), une page peut être marquée **« Page de marquage »**, avec son schéma (souvent une
page par schéma). Elle devient une **étape à part**, rangée après la dernière étape de montage, nommée
« Marquage final (B) ».

**Doublons** : un décalque déjà posé dans une étape et repris sur la page finale reste attaché à l'étape. Sur la
page finale, toucher son repère avec le même numéro le **relie** à la pose existante (affiché en grisé
« posé ét. 5 ») au lieu d'en créer une nouvelle. La séance du marquage final ne liste que les décalques restants.

### 3.4 Quand poser

Un décalque se pose toujours **après la peinture** des pièces de son étape (couleurs « avant montage » et « après
montage » de l'étape comprises). Pas de choix « Quand poser » : la pose suit l'étape. Le marquage final vient
après tout le montage et toute la peinture.

### 3.5 Décalque abîmé, peint à la place

« Peindre à la place » ouvre le **sélecteur de couleurs** de la brique 7 (§5.3) avec la palette de la maquette et
« + Nouvelle couleur » : Eric coche **une ou plusieurs couleurs** (cocarde bleu-blanc-rouge). Ces couleurs :

- sont rattachées à la pose du décalque, pas à une pièce ;
- entrent dans les besoins de la maquette (`KitNeeds`, via `resolveScheme`) comme les couleurs des pièces :
  pot proposé depuis le stock, sinon équivalent, sinon « manquante » → liste d'achats ; l'étape peut devenir
  « bloquée » ;
- se peignent **dans la séance décalques** de l'étape (à la place du décalque, après le vernis brillant), et non
  avec les séances de peinture des pièces ; la séance montre « 14 : peint — blanc XF-2, bleu 2 » ;
- une couleur ajoutée par « + Nouvelle couleur » rejoint la palette de la maquette (numérotée à la suite) ;
- annuler (« Remplacer par » ou « Ignorer » choisi ensuite) retire ces couleurs et le besoin associé.

L'état affiché reste « abîmé → peint ». La note sur le calque de l'étape devient facultative (pour tracer le
dessin à peindre).

## 4. Parcours et écrans

| Écran | Contenu |
| --- | --- |
| **Découpage (7a)** | Sur une page : interrupteur « Page de marquage » + choix du schéma. |
| **Pastilles**, outil **Décal** | Nouvel outil après Pièce : **Peinture \| Pièce \| Décal \| Notes** (+ Étape au lot 7). Pavé : boutons des planches de la maquette (« Boîte », « Cartograf 48-112 ») — la dernière utilisée reste choisie — et pavé numérique. Eric tape `14` puis touche le repère imprimé ; la pose est créée dans l'étape. Sur la page de marquage, un numéro déjà posé ailleurs propose « Relier à l'ét. 5 » (par défaut) ou « Nouvelle pose ». La liste « Dans cette étape » montre les décalques à part des pièces. |
| **Établi** (étape) | Bloc « Décalques » après les pièces : une case par pose, numéro + planche. Toucher = posé ; appui long = « Abîmé… ». Rappel en tête : « Vernis brillant avant » / « Vernis mat après ». |
| Abîmé (dialogue) | « Remplacer par » (autre planche de la maquette : planche + numéro), « Peindre à la place » (sélecteur de couleurs, §3.5 ; outil Notes proposé ensuite), « Ignorer ». L'état reste visible (« abîmé → remplacé Cartograf 7 », « abîmé → peint »). |
| **Marquage final** | Étape à part dans l'arbre du planning ; même bloc « Décalques », avec les poses reliées en grisé. Compteur « 12 / 31 posés ». |
| **Stock**, catégorie **Décalques** | Filtre « Catégorie » de l'écran Stock : Peintures \| Consommables \| Décalques. Liste des planches du commerce : marque, réf., échelle, sujet, état, maquette affectée ou « en stock ». Filtres soulignés « Toutes \| En stock \| Affectées » ; « + Ajouter une planche ». Fiche : état, affecter à une maquette (ou la reprendre), importer sa notice de marquage. |
| Fiche maquette | Ligne « Décalques : planche de la boîte + Cartograf 48-112 » ; « Ajouter une planche » (choisir parmi les planches du Stock, ou créer). |
| Consommables (existant) | Champ « Type » sur la fiche : aucun \| vernis brillant \| vernis mat \| assouplissant. |

Charte : `docs/screens.md`, style « Nuancier » ; les décalques ont leur propre repère, un **losange encre** avec le
numéro en blanc (taille fixe à l'écran, comme les pastilles), pour ne pas se confondre avec les marques de couleur.

## 5. Planning et séances

- Toute étape qui porte au moins un décalque reçoit, après sa peinture, une **séance décalques** en trois temps :
  vernis brillant → décalques (et décalques peints à la place, §3.5) → vernis mat.
- Le marquage final a la sienne.
- Une étape est **prête à monter** (lot 11) sans attendre ses décalques ; une étape n'est **terminée** que
  décalques posés (ou abîmés traités).
- **Option « Regrouper les décalques »** (par maquette, désactivée par défaut, réglable depuis le planning) :
  les séances décalques d'étapes qui se suivent sont fusionnées en une seule (un vernis brillant, tous leurs
  décalques, un vernis mat), placée après la dernière de ces étapes. Le marquage final peut absorber la dernière
  séance si aucune étape de montage ne les sépare. Désactiver l'option rétablit une séance par étape ; les états
  des décalques ne changent pas.

## 6. Stock et achats

- Une maquette qui a au moins une pose de décalque a trois **besoins génériques** : **vernis brillant**,
  **vernis mat**, **assouplissant**. Ce sont des consommables (existant), pas des peintures du catalogue.
- Un besoin générique est **couvert** dès qu'un consommable de ce type est en stock et non vide, quelle qu'en soit
  la marque (Micro Sol, Mr. Mark Softer, Tamiya X-22…). Aucun produit précis n'est demandé.
- Sinon, une ligne « Assouplissant (au choix) » passe dans la liste d'achats, rattachée à la maquette ; les étapes
  à décalques sont « bloquées » (lot des étapes bloquées) avec « manque assouplissant », sans blocage dur. La
  ligne disparaît dès qu'un produit de ce type entre en stock.
- Durée du besoin (lot 15) : vernis brillant et assouplissant tant qu'il reste un décalque à poser ; vernis mat
  jusqu'à ce que l'étape ou le marquage final soit terminé.
- Les couleurs d'un décalque peint à la place (§3.5) sont des besoins de peinture ordinaires.
- Une planche du commerce n'est pas un besoin calculé : elle s'achète à la main (ajout à la liste d'achats depuis
  sa fiche, état « à acheter »).
- Vérifier l'état réel des tables de consommables avant de créer quoi que ce soit (champ de type existant ou non ;
  aujourd'hui `StockItem` ne porte qu'un libellé libre pour un consommable).

## 7. À reprendre dans la brique 9 (variantes)

Hors brique 10. **Intégré à `docs/specs_variantes.md` (§3.6 et §5) et livré avec la 9a** (30/12/2026, build 27), sauf la
ligne « Planche(s) » de la comparaison (9c) :

- une variante suit les décalques de son **schéma de départ** (`baseScheme`) ;
- exception à « une variante ne crée pas de pose » : en mode variante, l'outil **Décal** pose les décalques d'une
  **planche du commerce** affectée à la variante, sur sa page de marquage ;
- une variante peut **masquer** des décalques de la boîte (« ne pas poser ») sans les supprimer de l'original ;
- les couleurs d'un décalque peint à la place suivent la correspondance de la variante comme celles des pièces ;
- la comparaison des variantes (9c) gagne une ligne « Planche(s) » ;
- données à ajouter alors : `DecalPlacements.variantId` (nullable = original), `DecalSheets.variantId`
  (nullable : planche réservée à une variante de sa maquette), table `DecalPlacementHidden` (`placementId`,
  `variantId`).

## 8. Données (drift)

Migration, `schemaVersion` + 1 :

- `DecalSheets` : `id`, `origin` (`kit` | `aftermarket`), `brand`, `reference`, `scale`, `subject`,
  `stockState` (`new` | `started` | `used_up`, commerce seulement), `kitId` (nullable : planche de la boîte,
  ou planche du commerce affectée ; `null` = planche du commerce en stock), `notes`. Pas de table
  d'affectation : une planche a une maquette au plus.
- `Decals` : `id`, `sheetId`, `number` (texte).
- `DecalPlacements` : `id`, `kitId`, `stepId`, `decalId`, `scheme` (nullable = tous), box (`x`, `y`, `w`, `h`
  sur la page), `state` (`todo` | `applied` | `damaged`), `damageOutcome` (nullable : `replaced` | `painted` |
  `ignored`), `replacedById` (nullable), `linkedPlacementId` (nullable : repère de la page de marquage relié à
  une pose d'étape).
- `DecalPlacementColours` : `placementId`, `swatchId` (`PaletteSwatches`) — couleurs d'un décalque peint à la
  place ; lues par `resolveScheme` / `KitNeeds` comme les couleurs des poses de pièces.
- `Steps.kind` : `assembly` (défaut) | `marking` ; `Steps.scheme` pour une page de marquage.
- `Kits.groupDecalSessions` : booléen, `false` par défaut (§5).
- Consommables : champ de type (`none` | `gloss_varnish` | `matt_varnish` | `decal_softener`) s'il n'existe pas ;
  les besoins génériques sont calculés, pas stockés.
- Export d'apprentissage (§7 de la brique 7) : ajouter la classe « décalque » aux boîtes exportées.

## 9. Questions

- [x] Ordre : décalques **avant** les variantes (12/12/2026).
- [x] Regroupement des séances décalques : option, désactivée par défaut (12/12/2026).
- [x] Planche du commerce : une seule maquette au plus (12/12/2026).
- [x] Assouplissant : besoin générique, comme les vernis (12/12/2026).
- [x] Décalque abîmé peint à la place : crée un besoin de couleur (12/12/2026).
- [x] Repère en losange ; planches dans le Stock, catégorie Décalques (13/12/2026).
- [x] Page avec zones d'étape refusée comme page de marquage ; marquage final sur plusieurs pages (13/12/2026).

## 10. Découpage

- **10a** (faite, 13/12/2026) : données, planche de la boîte créée d'office, page de marquage au découpage.
  Précisions d'Eric : une page avec des zones d'étape est refusée (pas de suppression automatique) ; un marquage
  final peut couvrir plusieurs pages (une étape par schéma) ; schémas proposés : ceux de la palette, sinon A, B, C,
  plus « Tous ». Données réelles : `BuildSteps.kind` (`assembly` | `marking`), numéros de marquage à part
  (`markingStepBase`) ; état de planche `fresh` | `started` | `usedUp` (`new` est un mot réservé en Dart).
- **10b** (faite, 20/12/2026) : outil Décal dans l'écran Pastilles, liens page de marquage ↔ étapes. Écarts :
  pas d'interrupteur « Décalques » (la barre du haut déborde ; « Pastilles » masque aussi les décalques) ; le
  repère imprimé est encadré automatiquement autour du toucher (comme les pièces), le losange se place au coin
  du cadre ; les marquages viennent après la dernière étape dans la navigation ‹ › ; un repère relié peut être
  « compté à part » ensuite ; les boîtes des décalques entrent dans l'export d'apprentissage (`decal_marker`).
- **10c** : établi et marquage final (cases, abîmé : remplacer, peindre à la place avec besoin de couleur,
  ignorer), séances au planning, option de regroupement. Coupée en deux (20/12/2026) :
  - **10c-1** (faite) : bloc « Décalques » de l'étape à l'établi (toucher = posé, appui long = « Abîmé… »,
    rappels vernis brillant / mat sans case), dialogue abîmé (Remplacer par : planche + numéro libre ; Peindre à
    la place : couleurs de la palette du schéma actif ; Ignorer ; « Pas abîmé »), marquage final à l'établi
    (après la dernière étape avec ›, et « Après le montage » dans « À prévoir »), décalques reliés grisés « posé
    ét. 5 », compteur hors reliés ; « Étape terminée » / « Marquage terminé » prévient s'il reste des décalques
    (« Terminer quand même »). Les besoins comptent déjà toute la palette : une couleur choisie pour peindre à la
    place y est déjà.
  - **10c-2** (faite) : planning (case « MF (B) » dans l'arbre, séances vernis brillant → décalques → vernis mat, filtre
    « Décalques », « Regrouper les décalques »), « + Nouvelle couleur » d'un décalque abîmé (couleur ajoutée à la
    palette, retirée si le décalque change de sort et qu'elle ne sert nulle part). Réalisé : cases « MF » après
    la dernière colonne de l'arbre (losange sur les étapes à décalques), « Séances décalques » dans « À prévoir »
    avec l'interrupteur « Regrouper » et « Séance » (écran en trois moments : vernis brillant, décalques et
    couleurs à peindre à la place, vernis mat ; rien n'est stocké pour les vernis). Regroupées : étapes qui se
    suivent dans l'ordre personnel, marquage final repris s'il clôt le montage. Couleur ajoutée marquée
    `PaletteSwatches.addedForDecal` (migration 33) ; un « Annuler » du dialogue la retire aussi ; supprimer la
    pose du décalque la garde (pour l'annulation).
- **10d** : planches du commerce (catégorie Décalques du Stock, affectation, notice de marquage), type des consommables,
  besoins génériques et achats. Coupée en deux (20/12/2026) :
  - **10d-1** (faite) : type des consommables (dialogue « Ajouter un consommable » / « Modifier le consommable » :
    nom, type, pots ; type rappelé sur la carte du Stock), besoins génériques (section « Besoins des décalques » de
    l'onglet Besoins dès qu'un décalque est posé dans le schéma actif ; couvert par un consommable du type avec un
    pot), lignes « Vernis mat (au choix) » de la liste d'achats (« Pour les décalques : … », exemples de produits),
    réception d'une ligne au choix = consommable « Vernis mat » du bon type (à renommer). Écart : pas de blocage
    d'étape dans l'arbre (une étape reste prête à monter sans ses décalques) ; « Il manque assouplissant » est
    signalé sur « Séances décalques » (avec « Liste d'achats ») et dans l'écran de séance, au moment concerné.
  - **10d-2** (faite) : planches du commerce. Stock, catégorie « Décalques » (« Ajouter une planche » : marque,
    référence, échelle, sujet, état, « À acheter ») : liste filtrée « Toutes | En stock | Affectées » et fiche de la
    planche choisie (état, « À acheter », maquette, « Remettre en stock », notice de marquage, « Modifier »,
    « Supprimer », « Affecter à une maquette » / « Changer de maquette »). Fiche maquette : section « Décalques »
    (planches, « Retirer », « Ajouter une planche » : une du stock ou une nouvelle) et « Besoins des décalques ».
    Notice de marquage : importée (photo, galerie, PDF) à la fin de la notice de la maquette, pages marquées
    « page de marquage » tous schémas (`ManualPages.decalSheetId`, migration 34). Achat : ligne « Planche de
    décalques » de la liste d'achats (`PurchaseMarks.decalSheetId`), « Reçu » sans pots. Précisions : une planche
    qui quitte sa maquette (autre maquette, retour au stock, suppression) emporte ses décalques posés **et les
    pages de sa notice de marquage**, après confirmation (les images sont rangées avec la maquette) ; un décalque
    d'une autre planche remplacé par l'un des siens redevient « abîmé » à traiter ; une maquette supprimée rend ses
    planches du commerce au stock. Pas de seconde planche de la boîte pour l'instant.

Chaque sous-brique se termine par une appli qui se lance sur la tablette, un `flutter analyze` propre, des tests
et un commit ; Eric valide avant la suivante.

## 11. Critères d'acceptation

- Poser 30 décalques sur une notice se fait au même rythme que les pièces (numéro + toucher).
- Un décalque repris sur la page finale n'est jamais compté deux fois.
- À la fin, « Marquage final » affiche 0 décalque à poser, ou la liste des abîmés et leur sort.
- Sans vernis brillant en stock, il apparaît dans la liste d'achats et les étapes à décalques sont signalées.
- Avec Mr. Mark Softer en stock, aucune ligne « assouplissant » n'apparaît, même si la maquette est Tamiya.
- Un décalque abîmé peint en blanc XF-2, absent du stock, fait apparaître XF-2 dans la liste d'achats ; choisir
  ensuite « Remplacer par » l'en retire.
- Option de regroupement activée puis désactivée : le planning revient à une séance par étape, sans perte d'état.
- Une planche du commerce n'apparaît jamais sur deux maquettes à la fois.
- Tout fonctionne en mode avion.

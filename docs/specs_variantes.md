# ScaleShade — Spec brique 9 : variantes de schéma de peinture

Déc. 12, 2026 · @Eric · statut : **validée le 12/12/2026** (remplace la version du 06/12 : « Remplacer » et
« Scinder » séparés laissent la place à une correspondance de couleurs suivie d'un passage guidé). Plus aucune
question ouverte. Faite après la brique 10 (décalques, validée le 30/12/2026). **9a validée le 30/12/2026** (build 28,
migration 36). **9b validée le 30/12/2026** (build 29, migration 37). **9c validée le 30/12/2026** (build 30, sans
migration) : brique 9 terminée. Écarts : §10.

Complète `docs/specs.md` (parcours 1, points 7 et 8 ; « Variantes » du plan de peinture),
`docs/specs_lecture_auto.md` (brique 7 : pastilles, pièces, poses, « Quand peindre », notes du lot 4) et
`docs/specs_decalques.md` (brique 10, §7 : ce que les variantes doivent reprendre des décalques). Copie de travail
du dépôt ; original dans le projet claude.ai « Application Gestion Maquette » (`specs/SPEC_variantes_schema.md`).

## 1. Objectif

Une fois les couleurs posées sur l'original (notice lue et pastilles posées étape par étape), créer simplement
un **schéma de couleurs différent**, comme sur la photocopie annotée :

1. sur une vue d'ensemble, décider ce que devient chaque couleur (« le blanc devient noir », « le blanc
   devient rouge et bleu ») ;
2. repasser étape par étape **seulement là où l'appli ne peut pas deviner** (une couleur qui en devient
   plusieurs), en traçant au stylet où va chaque couleur, et retoucher librement une pièce si besoin.

Deux temps distincts :
- **réflexion** : on crée, compare et ajuste des variantes ;
- **réalisation** : une variante est choisie (le *schéma actif*) ; la notice, l'établi, le planning, le
  contrôle du stock et la liste d'achats ne montrent qu'elle.

## 2. Décisions

Reprises du 05-06/12/2026 :
- **Jusqu'à 4 variantes** à côté de l'original, par maquette. Au-delà, « Nouvelle variante » est grisé avec
  le message « 4 variantes au plus : supprime-en une ».
- **Une seule variante affichée sur la notice** : le schéma actif. Pas d'affichage de l'ancien code à côté.
- Changer de schéma actif reste possible pendant la réalisation (simple confirmation).
- **Brique 9**, après la brique 8 ; la brique 8 lit la palette par `resolveScheme`.
- **Hors V1** : poser une pièce que l'original ne pose pas (pose nouvelle propre à une variante).
- **Export Markdown de la comparaison** : facultatif, en dernier point de la 9c.

Nouvelles (12/12/2026) :
- **Parcours en deux temps** : écran **Correspondance** (une ligne par couleur de l'original), puis **passage
  guidé** dans l'écran Pastilles en mode variante.
- **Un vers un** (blanc → noir) : appliqué d'office à toutes les pièces, rien à repasser.
- **Un vers plusieurs** (blanc → rouge + bleu) : les pièces concernées sont **à répartir** ; le passage guidé ne
  visite qu'elles, un toucher par pièce.
- **Retouche libre** d'une pièce pendant le passage : une pose peut recevoir dans la variante une liste de
  couleurs différente de la correspondance.
- Une pose **« Aucune »** dans l'original (pièce montée sans peinture) peut recevoir une ou plusieurs couleurs
  par retouche dans une variante : la pose existe déjà, la variante ne fait que changer sa liste de couleurs.
- Plus de « Remplacer » ni de « Scinder » comme opérations séparées : la correspondance couvre le remplacement,
  la répartition et la retouche couvrent le scindage.
- Tant qu'une couleur n'est pas répartie, le stock et les achats comptent **toutes** ses couleurs cibles comme
  nécessaires : on peut commander avant d'avoir tout réparti.
- **Un calque de notes par variante** : pour tracer au stylet où va chaque couleur quand une couleur est
  scindée (zones rouge / bleu sur une pièce, limites de masquage). Les notes de l'original restent visibles en
  dessous.
- **Articulation avec l'existant** (§3.4) confirmée : une variante part d'un schéma A/B/C de la notice ; elle
  change la couleur demandée, le pot est proposé comme pour l'original ; numéros 5a/5b et `V1`.
- **Décalques** (brique 10, faite avant) : la 9a reprend le §7 de `docs/specs_decalques.md` (décalques suivant le
  schéma de départ, planche du commerce propre à une variante, décalques de la boîte masqués, ligne « Planche(s) »
  de la comparaison) et l'intègre ici (§3.6).

## 3. Principe

Une pose (une pièce dans une étape) porte zéro, une ou plusieurs couleurs, chacune pointant vers une
**pastille** de l'original. Une variante n'enregistre que des **écarts** :

### 3.1 Correspondance (écart de pastille)

Pour chaque pastille de l'original, la variante dit ce qu'elle devient :
- **inchangée** (aucun écart) ;
- **une cible** : remplacée partout (un vers un) ;
- **plusieurs cibles** : à répartir pièce par pièce (un vers plusieurs).

Une cible est soit une **couleur de la variante** (peinture du catalogue, code hors catalogue ou mélange,
mêmes règles qu'en brique 7 : pas de lien au stock pour un mélange en V1), soit une **pastille de l'original**
(« garder le blanc » pour une partie des pièces, ou rapprocher deux couleurs : « blanc → gris de la pastille 7 »).
Deux pastilles qui finissent sur la même peinture comptent pour un seul pot.

### 3.2 Répartition et retouche (écart de pose)

Un écart de pose donne la **liste complète des couleurs de cette pose** dans la variante (cibles de la
correspondance, couleurs de la variante, pastilles de l'original). Il naît de deux façons :
- **répartir** une pose qui porte une couleur « un vers plusieurs » : on choisit une ou plusieurs des cibles ;
- **retoucher** n'importe quelle pose, y compris une pose « Aucune » de l'original : on change sa liste de
  couleurs librement.

Chaque couleur d'un écart de pose garde son « Quand peindre » : hérité de la couleur d'origine qu'elle
remplace, « Avant montage » pour une couleur ajoutée (donc pour toute couleur donnée à une pose « Aucune ») ;
modifiable dans le sélecteur comme en brique 7.

Quand une pièce prend plusieurs couleurs (rouge **et** bleu), l'endroit de chacune se trace au stylet sur le
**calque de notes de la variante** (§3.5).

### 3.3 Ce qui suit l'original

Tout ce que la variante ne modifie pas suit l'original : un code corrigé, une pose ajoutée, déplacée ou
supprimée se répercute dans toutes les variantes. Une pose ajoutée plus tard sur une pastille « un vers
plusieurs » devient simplement « à répartir » dans la variante.

Une variante ne crée pas de pose ni de marque, et ne déplace rien : outils **Pièce**, **Étape** et déplacement
des marques indisponibles en mode variante. L'outil **Notes** reste disponible et écrit sur le calque de la
variante. Exception : l'outil **Décal** (§3.6).

### 3.4 Articulation avec l'existant (confirmée le 12/12/2026)

- **Schémas de décoration de la notice** (A, B, C…) : `Kits.scheme` et `PaletteSwatches.scheme`. Une variante
  **part d'un schéma de la notice** (`SchemeVariants.baseScheme`, null si la notice n'en a qu'un) : « Désert »
  part du schéma B. Choisir une variante pour la réalisation règle aussi `Kits.scheme` sur son `baseScheme`.
  Les 4 variantes au plus comptent pour la maquette entière, quel que soit leur schéma de départ.
- **Couleur demandée et pot** : la couleur demandée est ce que dit le schéma (« noir XF-1 ») ; le pot est ce
  qu'Eric prend dans son stock pour elle (`PaletteSwatches.paintId` pour l'original). Une variante change la
  **couleur demandée** ; le pot est ensuite proposé comme pour l'original : même référence en stock, sinon
  équivalent en stock, sinon « manquante » (→ achats). Il reste corrigeable à la main pour chaque couleur de la
  variante. Choisir dans le dialogue une peinture qu'Eric a en stock règle les deux à la fois. Le `paintId` de
  l'original ne s'applique qu'à l'original.
- Le « Changer » de l'écran Palette reste le réglage du pot de l'original ; les variantes passent par l'écran
  Schémas.
- **Numéros** : les cibles d'une pastille sont numérotées d'après elle (pastille 5 → 5a, 5b…) ; une couleur
  ajoutée par une retouche, hors correspondance, prend `V1`, `V2`… La numérotation de l'original n'est pas
  touchée.

### 3.5 Notes par variante

Chaque page de la notice a le calque de notes de l'original (lot 4) et, pour chaque variante, un **calque
propre**. Règles :
- en mode variante, l'outil Notes écrit sur le calque de la variante ; les notes de l'original s'affichent
  en dessous, atténuées (opacité réduite), et ne sont pas modifiables depuis la variante ;
- les interrupteurs de l'écran deviennent « Notes de l'original » et « Notes de la variante » (en plus de
  « Pastilles »), pour voir la page nue ou une seule couche ;
- à l'établi et dans l'écran Notice, on voit les notes de l'original et celles du **schéma actif** ; modifiables
  à l'établi comme aujourd'hui, chacune sur sa couche ;
- les notes de l'original ne se recopient pas dans la variante : une note ajoutée plus tard à l'original
  apparaît aussi sous la variante.

### 3.6 Décalques (repris du §7 de `docs/specs_decalques.md`)

- Une variante suit les décalques de son **schéma de départ** (`baseScheme`) et ceux « tous schémas ».
- En mode variante, l'outil **Décal** pose les décalques d'une **planche du commerce réservée à la variante**, sur sa
  page de marquage ; ces poses n'existent que dans la variante.
- Une variante peut **masquer** un décalque de la boîte (« Ne pas poser ») sans le supprimer de l'original.
- Les couleurs d'un décalque peint à la place suivent la correspondance de la variante.
- La comparaison (9c) gagne une ligne « Planche(s) ».

## 4. Parcours et écrans

| Écran | Contenu |
| --- | --- |
| **Schémas** (depuis la fiche maquette) | Original + variantes (4 au plus), avec schéma de départ et état (« 9 pièces à répartir », « prête »). Actions : Nouvelle (choix du schéma de départ s'il y en a plusieurs), Dupliquer, Renommer, Supprimer (annulable), **Choisir pour la réalisation**. Schéma actif marqué. Ouvrir une variante mène à sa Correspondance. |
| **Correspondance** (écran principal d'une variante, paysage) | Une ligne par pastille de l'original : numéro, couleur d'origine → cible(s), nombre de pièces, pot proposé et état du stock de chaque cible (pastille rouge si manquante), état : « inchangée », « remplacée », « 14 pièces à répartir », « répartie ». Toucher une ligne surligne ses pièces sur une vignette de la notice. En bas : **« Répartir (N) »** (passage guidé, grisé à 0) et « Retoucher étape par étape » (mode variante sans file). |
| Choix des cibles (dialogue, depuis une ligne) | Sélecteur de peinture : d'abord le stock, puis les équivalents de la couleur d'origine, puis tout le catalogue ; saisie libre d'un code ou d'un mélange. **« + Ajouter une couleur »** pour passer en un vers plusieurs ; « Garder la couleur d'origine » comme cible possible ; « Utiliser une autre pastille » (liste de la palette). « Changer de pot » par cible. « Revenir à l'original ». Rappel « 14 pièces concernées ». |
| **Passage guidé** = écran Pastilles en **mode variante** | Bandeau en haut : « Variante : Désert — 9 à répartir », « Terminer ». Les poses montrent les couleurs de la variante. **« Pièce suivante à répartir »** saute à la prochaine pose à répartir (toutes étapes, dans l'ordre des étapes) ; la pose est surlignée en « à vérifier » (`#FBEBD9`). Sélecteur réduit : une grosse case par cible (rouge, bleu, blanc) + « Plusieurs » ; un toucher valide et passe à la suivante. Le compteur descend jusqu'à 0. Outils : **Peinture \| Notes** (Pièce et Étape grisés). |
| Retouche libre (même écran) | Toucher n'importe quelle pose, y compris une pièce montée sans peinture, ouvre le sélecteur de couleurs habituel (brique 7, §5.3) avec la **palette de la variante** (pastilles résolues + couleurs de la variante) et « + Nouvelle couleur ». Une pose retouchée porte un petit repère ; « Rétablir » la rend à la correspondance (et à « Aucune » si c'était son état d'origine). |
| Notes de la variante (même écran) | Outil Notes de la brique 7 (§5.7) sur le calque de la variante ; couleurs du stylo proposées en tête : les cibles de la pose sélectionnée (rouge, bleu), pour tracer les zones. Notes de l'original atténuées dessous. |
| **Comparaison** (onglet de Schémas, 9c) | Une ligne par pastille d'origine, une colonne par schéma : cible(s), « à répartir (n) » s'il en reste, pastille rouge si manquante, « — » si la pastille n'est pas dans le schéma de départ ; couleurs `V1`… en fin de tableau. Lecture seule ; toucher une case ouvre la Correspondance. « Exporter en Markdown » (facultatif). |
| Notice, établi, planning, pièces peintes (existants) | Affichent les poses résolues et les notes selon le schéma actif. Rappel discret du nom du schéma actif en haut. Une pose encore à répartir dans le schéma actif s'affiche en « à vérifier » avec ses cibles en bandes. Une pose « Aucune » colorée par la variante apparaît dans les séances de peinture comme les autres. |

Charte : `docs/screens.md` et le style « Nuancier » (orange réservé aux actions et à la sélection ;
« à vérifier » en `#FBEBD9`).

**Marques de couleur sans pièce** (brique 7, §5.4) d'une pastille « un vers plusieurs » : affichées avec les
cibles en bandes ; elles entrent dans la file « à répartir » (un toucher : une cible). Les marques proches d'une
pièce suivent l'affichage, sans répartition.

## 5. Données (drift)

Migration, `schemaVersion` + 1 (vérifier l'état réel des tables avant de créer quoi que ce soit) :

- `SchemeVariants` : `id`, `kitId`, `name`, `baseScheme` (texte nullable), `sortOrder`, `createdAt`. Au plus 4
  par maquette (contrôle dans le dépôt).
- `Kits.activeVariantId` : nullable ; `null` = original.
- `VariantColours` (couleurs propres à la variante) : `id`, `variantId`, `paintId` nullable (couleur demandée),
  `manualCode` nullable, `potPaintId` nullable (pot choisi ; null = proposition automatique), `fromSwatchId`
  nullable (pastille d'où elle est issue, pour le numéro 5a ; null = `V1`…), `suffix`, `label` facultatif,
  `sortOrder`.
- `VariantSwatchTargets` (correspondance) : `variantId`, `swatchId` (pastille de l'original), `sortOrder`, et
  **une** cible : `targetColourId` (→ `VariantColours`) ou `targetSwatchId` (→ pastille de l'original).
  Aucune ligne = inchangée ; une ligne = un vers un ; plusieurs = un vers plusieurs.
- `VariantPlacements` (écart de pose) : `id`, `variantId`, `placementId`, `origin` (`split` | `edit`). Clé
  (`variantId`, `placementId`). Présent = la liste de couleurs de la pose est redéfinie (aussi pour une pose
  sans couleur dans l'original).
- `VariantPlacementColours` : `variantPlacementId`, `colourId` ou `swatchId` (un seul des deux),
  `paintAfterStepId` nullable (comme `PlacementColours`), `sortOrder`, `isPainted` (ajout de la 9a : une couleur
  propre à la variante n'a pas de ligne dans l'original pour porter la case). Liste vide = « Aucune ».
- `VariantMarkTargets` : `variantId`, `markId` (`ColourMarks`), `colourId` ou `swatchId`. Répartition d'une
  marque sans pièce.
- **Notes** : `VariantNotes` (`variantId`, `pageId`, `annotations`), un calque JSON par page et par variante. Il n'y a
  pas de table des traits : ceux de l'original sont un JSON dans `ManualPages.annotations`, inchangé.
- `VariantPlacements.originalColours` et `colourCount` (9b) : couleurs de l'original et nombre de couleurs au moment du
  choix ; une différence rend la pose « à vérifier ».
- **Décalques** : `DecalPlacements.variantId` (null = original), `DecalSheets.variantId` (null = tous schémas),
  `DecalPlacementHidden` (`placementId`, `variantId`).

**Résolution** : une seule fonction, `resolveScheme(kitId, variantId?)`. Elle renvoie les couleurs résolues
(numéro affiché, couleur demandée, pot proposé ou choisi, statut stock) et, pour chaque pose et chaque marque,
ses couleurs résolues ou l'état **à répartir** (avec les cibles possibles). Ordre pour une pose :
1. écart de pose → sa liste ;
2. sinon, chaque couleur de l'original passe par la correspondance : inchangée, une cible, ou plusieurs
   (→ pose à répartir) ;
3. sinon l'original (éventuellement « Aucune »).

Les **besoins** (stock, achats, bilan, planning) comptent les couleurs résolues ; pour une pose à répartir,
toutes ses cibles. Tous les écrans qui montrent une couleur passent par `resolveScheme`. La proposition de pot
réutilise `palette_review.dart`. Les notes d'une page se lisent par une requête (`pageId`, `variantId` du
schéma affiché) qui renvoie les deux couches.

**Règles :**
- Supprimer une variante supprime ses couleurs, ses écarts et **son calque de notes** (le message de
  suppression le dit : « … et 12 traits de notes ») ; si c'était le schéma actif, l'original redevient actif.
- Une pose ou une marque supprimée dans l'original supprime ses écarts (cascade). Une pastille de l'original
  supprimée supprime ses lignes de correspondance ; les écarts de pose qui la citent la perdent et passent « à
  vérifier ».
- **Changer la correspondance après répartition** : retirer une cible remet « à répartir » les poses réparties
  (`origin = split`) qui l'utilisaient, avec un message « 4 pièces repassent à répartir » et « Annuler ».
  Passer d'un vers plusieurs à un vers un supprime les écarts `split` de cette pastille (mêmes message et
  annulation). Les retouches (`edit`) et les notes ne sont jamais effacées sans le dire.
- Une pose **retouchée** dont l'original change ensuite (couleur ajoutée ou retirée) est marquée « à vérifier »
  dans la variante, jusqu'à ce qu'Eric la garde ou la rétablisse.
- Dupliquer copie couleurs, correspondance, écarts, notes **et suggestions refusées** (lot 17c) de la variante source.
- « Peinte » reste porté par la pose : changer de schéma actif ne décoche rien. Une pose « Aucune » colorée par
  la variante se coche « peinte » comme les autres.
- L'export d'apprentissage (brique 7, §7) n'exporte pas les notes, ni celles de l'original ni celles des
  variantes.

## 6. Exigence pour la brique 8 (Achats)

Inchangée : la brique 8 lit la palette par `resolveScheme(kitId, activeVariantId)`. La brique 9 enrichit la
fonction sans toucher aux écrans d'achats. Une pose à répartir compte toutes ses cibles dans les besoins.

Le module d'export Markdown de la brique 8 sert à l'export de la comparaison en 9c.

## 7. Découpage de la brique 9

- **9a** (validée le 30/12/2026, build 28) — tables et migration ; `resolveScheme` (correspondance un vers un, écarts de pose) ; branchement des
  écrans existants (notice, établi, planning, pièces peintes, bilan, achats) ; écran Schémas (créer, renommer,
  supprimer, choisir) ; écran Correspondance et dialogue des cibles en **un vers un** ; mode variante de l'écran
  Pastilles avec **retouche libre** (poses « Aucune » comprises) ; reprise du §7 des décalques.
- **9b** (validée le 30/12/2026, build 29) — **un vers plusieurs** : cibles multiples, état « à répartir », passage guidé (« Pièce suivante à
  répartir », sélecteur réduit), marques sans pièce, besoins comptant toutes les cibles, règles de changement de
  correspondance, poses « à vérifier » ; **calque de notes par variante** (outil Notes en mode variante, deux
  couches affichées, interrupteurs, établi).
- **9c** (validée le 30/12/2026, build 30, export compris) — comparaison, dupliquer (notes comprises) ; puis, **facultatif**, export Markdown de la comparaison.
  Abandonné sans regret si Eric ne s'en sert pas.

Chaque sous-brique se termine par une appli qui se lance sur la tablette, un `flutter analyze` propre, des
tests de `resolveScheme` et un commit ; Eric valide avant la suivante.

## 8. Critères d'acceptation

- « Blanc → noir » change toutes les pièces blanches, sur toutes les pages, en un choix dans la Correspondance ;
  l'original n'est pas modifié.
- Choisir « noir XF-1 » sans l'avoir : un équivalent du stock est proposé comme pot, sinon le noir apparaît
  manquant dans la liste d'achats.
- « Blanc → rouge + bleu » sur 14 pièces : le passage guidé ne montre que ces 14 pièces et se fait en moins
  d'une minute (un toucher par pièce quand une seule cible suffit) ; les deux couleurs s'affichent 5a et 5b.
- Sur une pièce rouge **et** bleue, tracer les deux zones sur le calque de la variante sans quitter le passage
  guidé ; les traits n'apparaissent pas sur l'original ni sur les autres variantes.
- Donner une couleur à une pièce montée sans peinture dans l'original : elle apparaît dans les besoins, le
  planning et l'établi de la variante ; « Rétablir » la remet à « Aucune ».
- Avant répartition, la liste d'achats demande déjà le rouge et le bleu s'ils manquent.
- Corriger un code dans l'original se voit dans les variantes qui n'ont pas changé cette couleur ; une pose
  ajoutée dans l'original sur une couleur « un vers plusieurs » apparaît « à répartir ».
- Retirer une cible après répartition remet les pièces concernées à répartir, avec message et « Annuler ».
- Choisir pour la réalisation une variante partie du schéma B règle la maquette sur le schéma B.
- Stock, bilan, planning et achats ne reflètent que le schéma actif ; deux couleurs sur la même peinture ne
  comptent qu'un pot.
- 4 variantes au plus par maquette, tous schémas de départ confondus ; la 5e est refusée avec le message prévu.
- Changer de schéma actif ne perd aucune pose, aucune case « peinte » ni aucune note.
- Si l'export est fait : le fichier Markdown s'ouvre lisiblement sur le téléphone.
- Tout fonctionne en mode avion.

## 9. Questions

- [x] 4 variantes au plus à côté de l'original (05/12/2026).
- [x] Notice : seul le schéma actif est affiché, sans l'ancien code (05/12/2026).
- [x] Variantes en brique 9, après les achats ; brique 8 branchée sur `resolveScheme` (05/12/2026).
- [x] Poser une pièce que l'original ne pose pas : hors V1 (06/12/2026).
- [x] Export de la comparaison : Markdown seul, facultatif, en fin de 9c (06/12/2026).
- [x] Parcours : Correspondance puis passage guidé, un vers un d'office, un vers plusieurs à répartir,
      retouche libre (12/12/2026).
- [x] Notes : un calque par variante, pour tracer où vont les couleurs scindées ; notes de l'original
      visibles dessous (12/12/2026).
- [x] Pose « Aucune » de l'original : peut recevoir des couleurs par retouche dans une variante (12/12/2026).
- [x] §3.4 : variante partant d'un schéma A/B/C (4 variantes au plus pour la maquette entière) ; variante =
      couleur demandée, pot proposé comme pour l'original et corrigeable ; numéros 5a/5b et `V1` (12/12/2026).
- [x] Ordre : brique 10 (décalques) avant la brique 9 (12/12/2026).

## 10. État et écarts

### 9a (validée le 30/12/2026)

- `Kits.activeVariantId` est sans clé étrangère : la suppression d'une variante le remet à null dans le dépôt.

### 9b (validée le 30/12/2026, build 29)

- une pose ou une marque à répartir montre ses cibles **côte à côte** (pastilles), pas en bandes ; le nom de la pièce
  prend un « ? » (« B12 ? ») ;
- marque de couleur : elle suit les pièces de **la même étape** qui ont sa couleur dans l'original ; elle n'est à
  répartir seule que s'il n'y en a aucune ;
- les poses « à vérifier » passent aussi dans le passage guidé, après celles à répartir (« Garder » ou « Rétablir ») ;
- mode variante : outils **Peinture | Décal | Notes** ; Pièce et Étape ne sont pas montrés (au lieu de grisés) ;
- un décalque peint à la place, dont la couleur en devient plusieurs, se lit « XF-7 ou XF-8 » ;
- recadrer une page efface les notes des variantes sur cette page, comme celles de l'original ; la dupliquer les copie.

### 9c (validée le 30/12/2026, build 30)

- **Dupliquer** copie aussi les décalques « Ne pas poser » ; une planche du commerce réservée à la variante source et ses
  poses ne sont pas copiées (une planche ne sert qu'à une variante), l'appli le dit.
- **Comparaison** : la colonne « Original » porte aussi le numéro et le code de la couleur ; une couleur que le schéma
  affiché de l'original n'a pas y est notée « schéma B ». « inchangée » ne répète pas l'état du stock.
- Les couleurs `V1`, `V2`… de plusieurs variantes partagent une ligne : `V1` peut être une couleur différente dans chacune.
- **Export** : Markdown seul, sans dialogue de format.

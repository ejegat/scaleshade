# ScaleShade — Spec brique 9 : variantes de schéma de peinture

Déc. 6, 2026 · @Eric · statut : **validée sur le principe** (05-06/12/2026) ; points du §3.1 à confirmer avec
Eric au début de la 9a.

Complète `docs/specs.md` (parcours 1, points 7 et 8 ; « Variantes » du plan de peinture) et
`docs/specs_lecture_auto.md` (brique 7, qui fournit les pastilles et les poses de la notice). Copie aussi dans
le projet claude.ai « Application Gestion Maquette » (`specs/SPEC_variantes_schema.md`).

## 1. Objectif

Partir du schéma de la notice (pastilles + poses lues et validées) et créer simplement des **variantes** :
remplacer une couleur pour toutes les pièces qui la portent, ou seulement pour certaines, et garder plusieurs
variantes côte à côte pour réfléchir.

Deux temps distincts :
- **réflexion** : on crée, compare et ajuste des variantes ;
- **réalisation** : une variante est choisie ; la notice, le contrôle du stock et la liste d'achats ne montrent
  qu'elle.

## 2. Décisions (05-06/12/2026)

- **Scinder dès la V1** : on peut changer la couleur de quelques pièces seulement d'une pastille.
- **Jusqu'à 4 variantes** à côté de l'original, par maquette. Au-delà, le bouton « Nouvelle variante » est
  grisé avec le message « 4 variantes au plus : supprime-en une ».
- **Une seule variante affichée sur la notice** : celle choisie pour la réalisation (le *schéma actif*). Pas
  d'affichage de l'ancien code à côté.
- Changer de schéma actif reste possible pendant la réalisation (simple confirmation), sans autre règle.
- **Brique 9**, après la brique 8 (achats) ; la brique 8 lit la palette par `resolveScheme` dès le départ.
- **Hors V1** : peindre une pièce que la notice ne peint pas (pose nouvelle propre à une variante).
- **Export Markdown de la comparaison** : retenu mais **facultatif**, en dernier point de la 9c (voir §7).

## 3. Principe

Une pose ne porte pas une peinture : elle pointe vers une **pastille**. Une variante n'enregistre donc que des
**écarts** par rapport à l'original :

1. **Remplacer** : « pastille 5 (C28) → Vallejo 70.950 ». Toutes les poses de la pastille suivent.
2. **Scinder** : certaines poses d'une pastille passent sur une **pastille propre à la variante**, avec sa
   propre couleur. Les autres restent sur la pastille d'origine (remplacée ou non).
3. **Fusionner** : sans opération dédiée ; deux pastilles qui reçoivent la même peinture comptent pour un seul
   pot dans le stock et les achats.

Tout ce que la variante ne modifie pas suit l'original : une correction faite plus tard sur la lecture de la
notice (code corrigé, pose ajoutée ou déplacée) se répercute dans toutes les variantes.

La cible d'un remplacement peut être une peinture du catalogue, un code hors catalogue ou un mélange
(`manualCode`, mêmes règles qu'en brique 7 : pas de lien au stock pour un mélange en V1).

Une variante ne crée pas de pose : seules les pièces déjà peintes dans l'original peuvent changer de couleur.

### 3.1 Articulation avec l'existant (à confirmer avec Eric au début de la 9a)

Le code a déjà deux notions proches, qu'on garde :

- **Schémas de décoration de la notice** (A, B, C…) : `Kits.scheme` et `PaletteSwatches.scheme` (null = pastille
  commune). Proposé : une variante **part d'un schéma de la notice** (`SchemeVariants.baseScheme`, null si la
  notice n'en a qu'un). « L'original » = le schéma de la notice choisi, tel que lu. Choisir une variante pour la
  réalisation règle aussi `Kits.scheme` sur son `baseScheme`. Les 4 variantes au plus comptent pour la
  maquette entière, quel que soit leur schéma de départ.
- **Choix du pot** (`PaletteSwatches.paintId`, null = proposition automatique de `palette_review.dart`) : c'est
  le pot du stock utilisé pour la couleur demandée, pas un changement de couleur. Proposé : une variante change
  la **couleur demandée** (ce qui tient lieu de `manualPaintId` / `manualCode`) ; le pot est ensuite proposé de
  la même façon que pour l'original (même référence en stock, sinon équivalent, sinon manquante). Choisir dans
  le dialogue une peinture qu'Eric a en stock règle donc les deux à la fois. Le `paintId` de l'original ne
  s'applique qu'à l'original.
- Le « Changer » actuel de l'écran 3 (Palette) reste le réglage du pot pour l'original ; les variantes passent
  par l'écran Schémas.
- **Numéros** : les pastilles créées par un « Scinder » sont numérotées d'après leur pastille d'origine
  (5a, 5b…) ; la numérotation continue de l'original n'est pas touchée.

## 4. Écrans

| Écran | Contenu |
| --- | --- |
| **Schémas** (depuis la fiche maquette) | Liste : Original + variantes (4 au plus), avec leur schéma de départ. Actions : Nouvelle (copie de l'original, choix du schéma de départ s'il y en a plusieurs), Dupliquer, Renommer, Supprimer (annulable), **Choisir pour la réalisation**. Le schéma actif est marqué. |
| **Comparaison** (onglet de Schémas) | Une ligne par pastille d'origine, une colonne par schéma : code / peinture, pastilles scindées en sous-lignes, pastille rouge si la peinture manque au stock, « — » si la pastille n'est pas dans le schéma de départ de la colonne. Lecture seule ; toucher une case ouvre l'éditeur sur cette pastille. Bouton « Exporter en Markdown » (facultatif, 9c). |
| **Éditeur de variante** (paysage) | À gauche, la notice page par page avec les poses aux couleurs de la variante. À droite, le tableau **avant → après** : pastille d'origine, couleur d'origine, nouvelle couleur, nombre de pièces, état du stock. Toucher une ligne surligne ses poses sur la notice. |
| Remplacer (dialogue) | Sélecteur de peinture : d'abord le stock, puis les équivalents de la couleur d'origine, puis tout le catalogue ; saisie libre d'un code ou d'un mélange. « 14 pièces concernées ». Bouton « Revenir à l'original ». |
| Scinder (mode) | Sur une ligne, « Scinder » : on touche au stylet les poses à changer sur la notice (toutes pages), ou on les coche dans une liste groupée par étape. Compteur « 3 pièces sur 14 ». Puis choix de la couleur → nouvelle sous-ligne (5a). Une sous-ligne se supprime (ses poses reviennent sur la pastille d'origine). |
| Notice / étapes / pièces peintes (existants) | Affichent les poses résolues selon le schéma actif. Rappel discret du nom du schéma actif en haut de l'écran. |

Charte : celle de `docs/screens.md` (orange réservé aux actions et à la sélection ; « à vérifier » en
`#FBEBD9`).

## 5. Données (drift)

Migrations, `schemaVersion` + 1 :

- `SchemeVariants` : `id`, `kitId`, `name`, `baseScheme` (texte nullable, comme `Kits.scheme`), `sortOrder`,
  `createdAt`. Au plus 4 par maquette (contrôle dans le dépôt, pas en base).
- `Kits.activeVariantId` : nullable ; `null` = original.
- `VariantSwatchOverrides` : `variantId`, `swatchId` (pastille d'origine), `paintId` nullable (couleur
  demandée, peinture du catalogue), `manualCode` nullable, `potPaintId` nullable (pot choisi par Eric ; null =
  proposition automatique). Clé (`variantId`, `swatchId`). Absent = couleur d'origine.
- `VariantSwatches` : `id`, `variantId`, `parentSwatchId` (pastille d'origine scindée), `paintId` nullable,
  `manualCode` nullable, `potPaintId` nullable, `suffix` (`a`, `b`…), `label` facultatif. Pastilles créées par
  un « Scinder ».
- `VariantPlacementOverrides` : `variantId`, `placementId`, `swatchId` (la couleur de la pose qui change),
  `variantSwatchId`. Clé (`variantId`, `placementId`, `swatchId`). Depuis la brique 7 révisée (06/12/2026), une
  pose (une pièce dans une étape) porte plusieurs couleurs (`PlacementColours`) : « Scinder » porte sur **une
  couleur d'une pose**.

**Résolution** : une seule fonction, `resolveScheme(kitId, variantId?)`, renvoie les pastilles résolues
(numéro affiché, couleur demandée, pot proposé ou choisi, statut stock) et, pour chaque pose, la pastille
résolue. Ordre : écart de pose (scindé) → écart de pastille (remplacé) → original. **Tous** les écrans qui
montrent une couleur, le contrôle du stock, le bilan et la liste d'achats passent par elle, avec le schéma
actif. Elle réutilise la logique de proposition de pot de `palette_review.dart`.

**Règles :**
- Supprimer une variante supprime ses écarts et ses pastilles ; si c'était le schéma actif, l'original redevient
  actif.
- Une pose supprimée dans l'original supprime ses écarts de pose (cascade).
- Une pastille d'origine supprimée supprime ses écarts et les pastilles scindées qui en dépendent (cascade).
- Une pose **ajoutée** après un « Scinder » va sur la pastille d'origine. Dans chaque variante qui a scindé
  cette pastille, elle est marquée « à vérifier » dans l'éditeur jusqu'à ce qu'Eric la laisse ou la déplace.
- Les propositions de la brique 7 non validées (`isProposed`) sont visibles dans l'éditeur mais ne peuvent pas
  être scindées tant qu'elles ne sont pas validées.
- Dupliquer copie les trois tables d'écarts de la variante source.
- « Peinte » reste porté par la pose : changer de schéma actif ne décoche rien (une pièce déjà peinte l'est,
  quelle que soit la variante).

## 6. Exigence pour la brique 8 (Achats)

La brique 8 lit la palette par `resolveScheme(kitId, activeVariantId)` dès le départ. Tant que la brique 9
n'existe pas, `resolveScheme` ne renvoie que l'original (fonction simple, sans les tables de variantes, qui
s'appuie sur `palette_review.dart`). La brique 9 l'enrichit sans toucher aux écrans d'achats.

Le module d'export Markdown de la brique 8 est écrit de façon réutilisable (un tableau en entrée, un fichier
`.md` en sortie, partage Android), pour servir à l'export de la comparaison en 9c.

## 7. Découpage de la brique 9

- **9a** — tables et migration, `resolveScheme` complet, branchement des écrans existants (notice, étapes,
  pièces peintes, bilan, achats), écran Schémas (créer, renommer, supprimer, choisir), remplacer, éditeur de
  variante (tableau avant → après).
- **9b** — scinder (sélection au stylet et par liste), pastilles de variante (5a, 5b), poses « à vérifier ».
- **9c** — comparaison, dupliquer ; puis, **facultatif**, export Markdown de la comparaison avec le module de la
  brique 8 (une ligne par pastille, une colonne par schéma, mention « manque » pour les peintures absentes du
  stock). Abandonné sans regret si Eric ne s'en sert pas.

Chaque sous-brique se termine par une appli qui se lance sur la tablette, un `flutter analyze` propre, des
tests de `resolveScheme` et un commit ; Eric valide avant la suivante.

## 8. Critères d'acceptation

- Remplacer une couleur sur une maquette de référence change toutes ses poses en un geste, sur toutes les
  pages, et l'original n'est pas modifié.
- Scinder 3 pièces d'une pastille de 14 prend moins d'une minute.
- Corriger un code dans l'original se voit dans les variantes qui ne l'ont pas remplacé.
- Le contrôle du stock, le bilan et la liste d'achats ne reflètent que le schéma actif ; deux pastilles avec la
  même peinture ne comptent qu'un pot.
- 4 variantes au plus ; la 5e est refusée avec le message prévu.
- Changer de schéma actif ne perd aucune pose ni aucune case « peinte ».
- Si l'export est fait : le fichier Markdown s'ouvre lisiblement sur le téléphone (tableau rendu).
- Tout fonctionne en mode avion.

## 9. Questions

- [x] Scinder dès la V1 (05/12/2026).
- [x] 4 variantes au plus à côté de l'original (05/12/2026).
- [x] Notice : seul le schéma actif est affiché, sans l'ancien code (05/12/2026).
- [x] Variantes en brique 9, après les achats ; brique 8 branchée sur `resolveScheme` (05/12/2026).
- [x] Peindre une pièce non peinte dans la notice : hors V1 (06/12/2026).
- [x] Export de la comparaison : Markdown seul, facultatif, en fin de 9c (06/12/2026).
- [ ] §3.1 : variante partant d'un schéma A/B/C de la notice, variante = couleur demandée (le pot reste
      proposé comme aujourd'hui), numéros 5a/5b — à confirmer au début de la 9a.

# ScaleShade — Spec brique 7 : notice, saisie guidée

Déc. 6, 2026 · @Eric · statut : **livrée** (7a à 7e validées le 08/12/2026), complétée par les lots 2, 4, 6 et 7
d'ergonomie (lot 7, renvois d'étape, validé le 10/12/2026). Ménage le 10/12/2026.

Complète `docs/specs.md` (parcours 1, points 6 à 8) et `docs/specs_variantes.md` (brique 9, voir §8). Copie dans
le projet claude.ai : `specs/SPEC_notice_autodetection.md`.

## 1. Principe

La lecture automatique des repères près des pièces donnait moins de 10 % de détections justes : vérifier
prenait plus de temps que poser soi-même. **Décision (06/12/2026)** : on garde ce qui marche (numéros d'étape,
tableau des couleurs), le reste se saisit à la main, **vite et guidé**, et ces saisies entraîneront plus tard un
détecteur (YOLO).

## 2. Parcours de préparation d'une notice

1. **Import des pages** (brique 3, inchangé).
2. **Découpage des étapes** (7a, gardé) : numéros d'étape lus par ML Kit, zones proposées, retouches à la main.
3. **Tableau des couleurs** (7b, gardé) : lecture, validation par Eric, création des pastilles de la palette.
4. **Déclaration des pièces** (nouveau, 7c) : par grappe ou par numéro simple.
5. **Pose, étape par étape** (7d) : Eric place les marques de couleur et les pièces sur la notice, associe à
   chaque pièce ses couleurs pour cette étape, prend ses notes et saisit les renvois d'étape (lot 7).

## 3. Ce qui est gardé, retiré, reporté

| Élément | Sort |
| --- | --- |
| ML Kit, préparation et redressement des pages | gardé |
| 7a — numéros d'étape, zones proposées | gardé (reprise Revell « chiffres détourés » : reportée) |
| 7b — tableau des couleurs, validation, pastilles, repères de référence mesurés | gardé |
| Ancienne 7c (7c-1 aperçu, 7c-2 poses proposées) | **retirée de l'interface** ; le code reste dans l'historique git |
| Ancienne 7d — profils de notice, calibrage | **abandonnée** (le format du tableau des couleurs, Platz / Tamiya / Revell, reste choisi à la 7b) |
| Étape Grappes avec tracé sur le plan des pièces, lecture du plan, pièces inutilisées | **remplacée** par la déclaration simple du §4 |
| Repères collés, association pièce ↔ couleur par géométrie | abandonnés |
| Export d'entraînement, détecteur YOLO | gardés, adaptés aux saisies manuelles (§7) |
| Écran Repères (repères tracés à la main) | supprimé au lot 2 d'ergonomie ; repères existants gardés et exportés |

## 4. Déclaration des pièces (7c)

Faite une fois par maquette, après le tableau des couleurs. Deux modes, choisis par maquette
(`Kits.partNumbering`) :

- **Par grappe** : Eric ajoute les grappes une par une : nom (lettre imprimée `A`, `B`… ou nom libre),
  nombre de pièces, nombre d'exemplaires dans la boîte. Les pièces `A1` à `A30` sont créées d'office.
- **Numéro simple** (Revell…) : Eric saisit le nombre total de pièces ; les pièces `1` à `94` sont créées.
  Des grappes sans lettre restent possibles (nom libre, plage de numéros) mais facultatives.

On peut ajouter ou retirer une pièce à la main (pièce oubliée, pièce inutilisée). Le nom affiché d'une pièce
est `B28` ou `28`.

## 5. Pose étape par étape (7d)

Écran Pastilles (écran 4), en paysage : la notice à gauche, la zone de l'étape N mise en avant ; à droite,
la palette et le pavé de saisie. On avance étape par étape (Étape précédente / suivante). Outils :
**Peinture | Pièce | Étape | Notes** (Notes : lot 4 ; Étape : lot 7, renvois d'étape et « Sous-ensemble à part »).

### 5.1 Outil « Peinture » (anciennement « Pastille »)
Eric touche une pastille de la palette (couleurs lues en 7b), puis touche **sur la notice le repère couleur
imprimé** (■28, drapeau A<) autant de fois qu'il apparaît dans l'étape. Chaque toucher crée une **marque de
couleur** dans l'étape. La taille de la boîte vient de la taille du repère mesurée en 7b (ajustable).
La pastille reste sélectionnée jusqu'à ce qu'Eric en choisisse une autre.

### 5.2 Outil « Pièce »
Pavé de saisie : boutons des grappes déclarées (la dernière utilisée reste choisie) + pavé numérique.
Eric tape `28`, puis touche **sur la notice le repère de la pièce imprimé** (`B28`, ㉖). La pièce est posée
dans l'étape. Une pièce peut être posée dans plusieurs étapes (peinte à l'étape 2, montée à l'étape 5).
Une pièce non déclarée est refusée, avec « Ajouter B95 ? ».

### 5.3 Couleurs de la pièce pour l'étape
Dès que la pièce est posée, un sélecteur s'ouvre avec la palette : Eric coche **une ou plusieurs couleurs**
pour cette pièce à cette étape, puis valide (ou « Aucune » : pièce montée sans peinture).
**Pré-sélection** : les couleurs dont une marque (§5.1) est posée tout près de la pièce dans la même étape sont
pré-cochées en pointillé ; Eric confirme ou décoche. Simple calcul de distance, aucune lecture automatique.
Toucher une pièce déjà posée rouvre le sélecteur.

**Avant ou après montage** (lot 6 d'ergonomie, 09/12/2026) : sous la grille, « Quand peindre » donne une ligne par
couleur cochée, « Avant | Après montage », « Avant » par défaut (la pose reste à 3 touchers). « Après montage » =
à la fin de l'étape en cours ; le menu « fin de l'étape N ▾ » reporte à une étape plus loin (« après l'étape 6 »).
Choix par couleur : une pièce peut avoir sa base peinte sur grappe et un détail après assemblage. La liste « Dans
cette étape » note « après montage » ou « après ét. 6 ». Sous le titre de la liste, « Toute l'étape après
montage » bascule les couleurs et marques de l'étape encore en « avant » (les reports plus loin restent) ; quand
tout est après, il devient « Toute l'étape avant montage » ; message avec « Annuler ».

### 5.4 Marque de couleur sans pièce
Une marque de couleur qui n'est associée à aucune pièce de l'étape reste valable : elle compte dans les
couleurs de l'étape (peinture sur un sous-ensemble, détail du dessin). Affichée en « à vérifier » (`#FBEBD9`)
dans la liste de l'étape, sans bloquer. Toucher une marque propose « Peindre après montage… » (cette étape ou une
suivante) ou « Peindre avant montage » (peinture d'un sous-ensemble). Une marque n'a toujours rien à cocher : à
l'établi, elle apparaît dans « À peindre après assemblage » sans case.

### 5.5 Fin d'étape
Bouton « Étape vérifiée » : l'étape est complète (toutes les marques et pièces posées). Une page dont toutes
les étapes sont vérifiées passe « page vérifiée » (sert à l’export, §7).

### 5.6 La page reste lisible
Pastilles et étiquettes décalées du repère qu'elles désignent, **de taille fixe à l'écran** quel que soit le zoom
(lot 3) ; une marque laisse voir le repère imprimé (cadre, pas un aplat) ; interrupteurs « Pastilles » et « Mes
notes » pour voir la page nue.

### 5.7 Notes (lot 4)
Avec l'outil Notes, le stylet dessine sur le calque d'annotations de la page (barre Stylo, Surligneur, Gomme,
couleurs, Annuler posée sur la page) ; le doigt zoome. Traits d'épaisseur fixe à l'écran.

### 5.8 Renvois d'étape et sous-ensembles (lot 7)
Les notices redessinent un sous-ensemble monté plus tôt là où il est rattaché, avec son **renvoi** (③ cerclé,
flèche « de l'étape 3 »). Avec l'outil **Étape**, Eric tape le numéro de l'étape reprise sur le pavé numérique
(celui de l'outil Pièce, sans grappes ; « étapes 1 à N−1 » à droite), puis touche le renvoi imprimé : un renvoi
est créé dans l'étape en cours, cadre carré de 4,5 % de la largeur de page centré sur le toucher. Le numéro reste
tapé (un second renvoi est possible). Refus par un message : rien de tapé, étape inexistante (« Il n'y a pas
d'étape 15 : la notice en compte 12. »), étape non antérieure (« … tapez un numéro de 1 à 8. ») ; à l'étape 1 le
pavé est grisé. Rien n'est deviné.

Sur la page : cadre fin à l'encre, à l'échelle de la page, et repère « ↩ 8 » (bloc encre, chiffres blancs) de
taille fixe à l'écran au coin haut droit du cadre, sinon dessous ou à gauche, toujours dans la zone de l'étape (un
renvoi imprimé à cheval sur le bord de la zone, Shelby étape 6) ; masqués par l'interrupteur « Pastilles ». Toucher un renvoi
(outil Étape) : Déplacer (le toucher suivant le repose), Agrandir / Réduire le cadre, Retirer (avec « Annuler »).
Les **marques de couleur** se déplacent de la même façon (« Déplacer le repère »). Un renvoi dont l'étape reprise
ne vient plus avant (étapes renumérotées) est gardé, « à vérifier ».

Panneau « Dans cette étape » : une ligne « ↩ 8 Reprend l'étape 8 » par renvoi (toucher = aller à l'étape 8,
« Retirer »), puis la case **« Sous-ensemble à part »** (pas à l'étape 1) : l'étape part de pièces en vrac et ne
continue pas la précédente. Une étape sans renvoi suit celle d'avant ; règle du planning : `docs/decisions.md`.

Établi (étape en cours et question à l'arrivée) : « Reprend l'étape 8 : avoir le sous-ensemble prêt », et
« Sous-ensemble : ne continue pas l'étape précédente » sur une étape cochée. L'ordre des étapes ne change pas
(lot 8).

## 6. Données (drift)

Migrations, `schemaVersion` + 1. Réutiliser les tables existantes chaque fois que possible (vérifier
`Sprues`, `Parts`, `Placements` dans le schéma actuel avant de créer quoi que ce soit).

- `Kits.partNumbering` : `bySprue` | `plain`.
- `Sprues` : `id`, `kitId`, `name`, `partCount`, `copies`, `sortOrder`. Les champs de zone sur le plan des
  pièces ne servent plus (à supprimer s'ils existent et sont vides).
- `Parts` : `id`, `kitId`, `sprueId` nullable, `number`, `isUnused`. Nom affiché calculé.
- `ColourMarks` : `stepId` + `pageId` (pas la zone, recréée au recadrage), `swatchId`, rectangle (`x`, `y`, `w`,
  `h` en fractions de la page).
- `Placements` (pose de pièce) : `stepId` + `pageId`, `partId`, point de la pose et boîte du repère de pièce
  (trouvée autour du point touché) ; repères supplémentaires pour une pièce imprimée plusieurs fois. Plus de
  couleur portée directement.
- `PlacementColours` (nouveau) : `placementId`, `swatchId`, `isPainted`. Clé (`placementId`, `swatchId`).
  « Peinte » est porté ici : une pièce à deux couleurs peut avoir l'une peinte et pas l'autre.
- `PlacementColours.paintAfterStepId` et `ColourMarks.paintAfterStepId` (lot 6, version 26) : vide = peinte
  avant montage ; une étape = peinte après l'assemblage de cette étape (celle de la pose ou une suivante). Pas de
  clé étrangère : une étape disparue, ou passée avant l'étape de la pose après renumérotation, se lit « fin de
  l'étape de la pose ». Migration : tout en « avant ».
- `StepZones.isVerified` : booléen.
- `StepLinks` (lot 7, version 27) : `stepId` (étape qui reprend), `fromStepId` (étape reprise), `pageId`,
  rectangle (`left`, `top`, `width`, `height` en fractions de la page), `createdAt` ; clés étrangères en cascade
  sur les deux étapes et la page. Le numéro affiché se lit de l'étape reprise (suit les renumérotations).
- `BuildSteps.startsSubassembly` (lot 7) : « Sous-ensemble à part », faux par défaut.

**Règles :**
- Supprimer une étape supprime ses marques et ses poses (cascade) ; les couleurs reportées vers elle reviennent
  sur l'étape de leur pose, toujours après montage. Fusionner : les reports vers l'étape absorbée passent sur
  l'étape gardée.
- Renvois (lot 7) : supprimer l'une des deux étapes supprime le renvoi. Fusionner : les renvois de l'étape
  absorbée et ceux qui la reprenaient passent sur l'étape gardée, un renvoi qui se reprendrait lui-même est
  supprimé, la case « Sous-ensemble à part » est celle de la première des deux. Couper : les renvois de la seconde
  partie (centre du cadre) suivent la nouvelle étape. Renvois et case comptent comme saisie d'Eric
  (`hasOwnSteps`).
- Établi (lot 6) : l'étape se lit en trois temps, **À peindre avant** (couleurs « avant » de l'étape),
  **À assembler** (pièces posées, celles montées à nu signalées : sans couleur ou toutes « après »),
  **À peindre après assemblage** (couleurs reportées à l'étape, y compris depuis des étapes précédentes, et marques
  sans case). La question à l'arrivée porte sur les couleurs « avant » de l'étape et les couleurs « après » d'étapes
  précédentes non cochées ; « pendant que la couleur est sortie » et « prendre de l'avance » ne proposent que des
  couleurs « avant ». Supprimer une pastille supprime ses marques
  et ses `PlacementColours`. Supprimer une pièce supprime ses poses.
- Les couleurs d'une étape = pastilles de ses `PlacementColours` + pastilles de ses `ColourMarks`.
- Les besoins de la maquette (brique 8) = pastilles utilisées au moins une fois, résolues par
  `resolveScheme` ; inchangé.

## 7. Export d'entraînement et détecteur YOLO

**Export (7e)** : seules les pages vérifiées (§5.5) sont exportées, en `.zip` au format YOLO, partagé par le
menu Android. Boîtes : `step_number` (zones 7a), `colour_marker` (`ColourMarks`), `part_label`
(`Placements`), les repères du tableau des couleurs et, depuis le lot 7, `step_ref` (`StepLinks`, classe 7 ; les
classes 0 à 6 ne bougent pas, réexporter les pages après la pose des renvois). Les notices restent chez Eric.
Il se lance depuis l'**écran Apprentissage** (entrée du rail tout en haut, lot 2) : pages prêtes par maquette et au total, notices
complètes (10 à 20 conseillées), ce qui reste à faire, « Exporter N pages (.zip) ». Une page de tableau seul est
prête quand le tableau n'a plus de ligne à vérifier. Les repères tracés à la main avant le lot 2 restent exportés.

**Détecteur (après la brique 9)** : entraîné sur le PC (Ultralytics) dès 10 à 20 notices vérifiées,
modèle nano quantifié, branché pour **proposer** marques et pièces dans l'écran de pose (contour pointillé,
un toucher pour accepter). Activé seulement s'il fait gagner du temps sur les notices de référence. Les
modèles génératifs restent écartés.

## 8. Impact sur la brique 9 (variantes)

Une pose porte maintenant plusieurs couleurs. Dans `docs/specs_variantes.md`, « Scinder » porte sur une
**couleur d'une pose** : `VariantPlacementOverrides` devient (`variantId`, `placementId`, `swatchId`) →
`variantSwatchId`. Le reste (remplacer, `resolveScheme`) est inchangé.

## 9. Livré et choix faits en cours de route

7c validée le 06/12/2026 ; 7d (7d-1 modèle des poses, 7d-2 outils) et 7e validées le 08/12/2026. Choix retenus :
- la pré-sélection prend les marques à moins de 8 % de la largeur de la page ; une marque est « sans pièce » si
  aucune pièce de l'étape n'a sa couleur ; une marque touchée se change de couleur, s'agrandit, se réduit ou se
  retire ;
- « Étape vérifiée » passe à l'étape suivante ; un seul bouton pour une étape sur deux pages ;
- la boîte du repère de pièce est trouvée autour du point touché (rien sur une case couleur ; « Déplacer » la
  recalcule) ;
- pièce imprimée plusieurs fois dans une étape : une seule pose (couleurs, « peinte »), un repère de plus par
  impression, encadré pour l'export, retiré en le touchant ;
- lot 7 (validé le 10/12/2026) : renvois d'étape et « Sous-ensemble à part » (§5.8) ; une marque de couleur se
  déplace aussi (« Déplacer le repère »).

## 10. Critères d'acceptation

- Déclarer 4 grappes de 30 pièces prend moins d'une minute.
- Poser une pièce avec ses couleurs : 3 touchers en moyenne (numéro, repère, valider) quand la pré-sélection
  est juste.
- Notice Platz de référence entièrement posée en moins de 15 min.
- La vue étape montre pour chaque pièce ses couleurs, et pour l'étape la liste des peintures à préparer.
- Les anciennes poses sont reprises sans perte par la migration.
- Avec les pastilles affichées, tous les repères de couleur imprimés de l'étape restent visibles ; un geste
  masque toutes les pastilles.
- Tout fonctionne en mode avion.

## 11. Questions ouvertes

- [ ] Pré-sélection des couleurs proches : distance à régler à l'usage.
- [ ] Marque de couleur sans pièce : faut-il pouvoir la rattacher plus tard à un sous-ensemble ?

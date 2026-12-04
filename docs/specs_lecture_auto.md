# ScaleShade — Spec brique 7 : lecture automatique de la notice

Déc. 4, 2026 · @Eric · statut : **brouillon à valider**

Complète `docs/specs.md` (parcours 1, points 5 et 6) et `CLAUDE.md` (plan V1, brique 7). Les décisions
déjà prises ne sont pas rediscutées ici : lecture automatique dès la V1, sur l'appareil, sans IA générative ni
connexion, toujours corrigeable à la main ; détection des numéros d'étape faite en brique 7 avec le même
moteur que le reste.

## 1. Objectif

À partir des pages déjà importées (brique 3), l'appli **propose** :

1. les **zones d'étape**, à partir des numéros d'étape imprimés (écran 2b, en complément des zones manuelles
   de la brique 4) ;
2. les **couleurs demandées**, à partir du tableau des couleurs (écran 2), qui deviennent des pastilles ;
3. les **poses pré-placées**, à partir des codes couleur imprimés à côté des pièces à chaque étape (écran 4),
   en pointillé orange « à vérifier ».

Eric vérifie et corrige toujours : une proposition n'est jamais tenue pour juste tant qu'il ne l'a pas validée.

## 2. Ce qu'on lit sur une notice (cas de référence)

Notice Platz/NuNu, Audi R8 LMS GT3 au 1/24, 10 pages, scannées sans texte :

| Repère | Aspect | Exemple |
| --- | --- | --- |
| Étape | grand carré noir avec numéro blanc, suivi d'un titre | **1** Chassis Assembly |
| Pièce | lettre de grappe + numéro, en gras | `B28`, `C14`, `D1` |
| Couleur | numéro blanc dans un petit carré noir plein, collé à droite ou sous la pièce | ■28 |
| Décalcomanie | numéro dans un cercle (non utilisé en V1) | ㉔ |
| Tableau des couleurs | page 2 : Mr. Color ■n / Aqueous Hn / Model Master nnnn, noms en japonais | ■28 = H18 = 4681 |

Les noms de couleurs sont en japonais, mais les **codes** suffisent : c'est eux qui servent de point d'appui
(specs.md). Prototype rapide sur les pages 2 et 4 : les associations pièce → couleur trouvées sont justes,
mais à peu près une pièce sur deux est manquée quand la case touche le repère (« C8■33 »). La vérification
par Eric reste donc au cœur du parcours.

Chaque marque a ses conventions (exemples à confirmer sur de vraies notices : Tamiya cite des codes en texte
comme XF-1, Revell des numéros cerclés et des mélanges). D'où le profil de notice.

## 3. Profil de notice

Un profil décrit les conventions d'une marque. L'algorithme, lui, ne contient aucune règle propre à une marque.

| Champ | Rôle | Exemple Platz |
| --- | --- | --- |
| `name` | nom affiché | « Platz / NuNu » |
| `stepMarker` | style + motif des numéros d'étape | case pleine inversée, `^\d{1,2}$`, grande |
| `partMarker` | style + motif des repères de pièce | texte libre, `^[A-Z]\d{1,3}$` |
| `colorMarker` | style + motif des codes couleur près des pièces | case pleine inversée, `^\d{1,3}$`, petite |
| `colorCodeFormat` | traduit le code lu en code catalogue | `28` → `C28` (Mr. Color) |
| `paintBrand` | marque et gamme des codes cités | Mr. Hobby / Mr. Color |
| `association` | où chercher la couleur d'une pièce | à droite, puis dessous ; distance max |
| `colorTable` | colonne du tableau à retenir | 1re colonne (Mr. Color) |

Le style est l'un de : texte libre, case pleine inversée (blanc sur noir), case à contour, cercle. Les
tailles sont exprimées **en fraction de la hauteur de page**, puisque les pages sont des JPEG d'au plus 2400 px
de côté et non des scans à résolution fixe.

Il y a deux façons d'obtenir un profil :
- **profils fournis** : Platz/NuNu au départ, puis chaque marque ajoutée seulement après un essai sur une
  vraie notice ;
- **calibrage** sur une notice inconnue : Eric entoure au stylet un exemple de chaque type de repère, l'appli
  en déduit le style, la taille et le motif, montre aussitôt le résultat sur la page, puis enregistre le profil.

Le profil choisi est mémorisé par marque de maquette (`Kits.manufacturer`) et proposé d'office à la maquette
suivante de la même marque.

## 4. Chaîne de traitement

Le traitement tourne en tâche de fond (`Isolate`), page par page, avec une progression et un bouton Annuler.
Rien ne passe par le réseau.

1. **Préparation de la page** : JPEG en niveaux de gris, puis seuillage automatique (Otsu). Le redressement des
   photos prises de biais, reporté depuis la brique 3, se fait ici avant tout le reste.
2. **Repérage des cases** (styles case pleine, case à contour, cercle) : on cherche les taches d'encre sur
   toute la page, y compris celles imbriquées dans un cadre d'étape, puis on filtre par taille et proportions.
   Pour une case pleine : cadre encré à plus de 90 % et fond partiellement blanc (des chiffres dedans). On lit
   ensuite l'intérieur inversé en ne gardant que les chiffres.
3. **Texte libre** : reconnaissance de texte sur la page, puis on garde les mots qui correspondent aux motifs
   du profil.
4. **Repères collés** : quand on lit `C833`, on cherche une case couleur qui chevauche le mot et on coupe le
   mot à cet endroit (`C8` + `33`).
5. **Numéros d'étape → zones** : chaque numéro trouvé ouvre une zone qui s'étend jusqu'au cadre qui l'entoure,
   s'il y en a un, sinon jusqu'au numéro suivant. Les numéros manquants ou en double rendent la zone incertaine.
6. **Tableau des couleurs** : on repère la page et les lignes du tableau, et on retient la colonne indiquée
   par le profil. Chaque code lu donne une couleur demandée.
7. **Couleur de chaque pièce** : pour chaque repère de pièce situé dans une zone d'étape, on prend la case
   couleur la plus proche dans les directions prévues par le profil. Une case qui ne se rattache à aucune
   pièce est une couleur de zone : elle est proposée sans pièce, et Eric l'attribue.
8. **Indice de confiance** pour chaque proposition : confiance de la lecture, respect du motif, distance entre
   pièce et couleur, cohérence avec le reste (code présent dans le tableau, lettre de grappe déclarée).

## 5. Écrans (maquettes existantes)

Pas de nouvel écran principal. On remplit les états « à vérifier » déjà prévus dans `docs/screens.md`.

| Écran | Ce qui change |
| --- | --- |
| 2 Notice | bouton « Lire la notice » (choix ou calibrage du profil) ; tableau des couleurs encadré sur la page ; liste des couleurs lues à droite, lignes incertaines en « à vérifier » (`#FBEBD9`) |
| 2b Découpage | zones proposées ; zone incertaine en pointillé ; outils Tracer / Fusionner / Couper / Supprimer inchangés |
| 3 Palette | les couleurs lues créent les pastilles (`manualCode`, `manualPaintId` si le code est au catalogue) ; la proposition de peinture existante (`palette_review.dart`) s'applique |
| 4 Pastilles | poses pré-placées en contour pointillé orange ; un toucher valide, un glisser déplace, la corbeille supprime ; bouton « Tout valider pour cette étape » |
| nouveau dialogue | Calibrage : 3 consignes (« Entoure un numéro d'étape / une pièce / un code couleur »), aperçu, Enregistrer |

Dès qu'Eric touche ou déplace une proposition, elle devient une donnée à lui.

## 6. Données (drift)

On s'appuie sur les tables existantes. Le moins de nouveautés possible :

**Colonnes ajoutées** (migration, `schemaVersion` + 1) :
- `StepZones.isProposed`, `PaletteSwatches.isProposed`, `Placements.isProposed` : booléen, `false` par défaut.
  Une proposition validée ou modifiée passe à `false`.
- `Placements.confidence`, `PaletteSwatches.confidence` : réel nullable, renseigné pour les propositions
  (sert au tri « à vérifier d'abord »).

**Nouvelles tables :**
- `ManualProfiles` : `id`, `name`, `rulesJson`, `isBuiltIn`.
- `Kits.manualProfileId` : profil utilisé par la maquette (nullable).
- `PageReadings` : `pageId`, `readAt`, `resultJson` (repères bruts trouvés, positions en fractions de page).
  Ça permet de recalculer les associations sans relire l'image, et de reprendre le calibrage.

**Règles :**
- Relancer la lecture ne remplace **que** les éléments `isProposed = true`. Ce qu'Eric a validé ou saisi
  n'est jamais touché.
- Une pose proposée exige une pièce. Le comportement actuel s'applique (pièce créée à la première pose). Si la
  lettre de grappe n'est pas déclarée (`Sprues`), la pose est marquée « à vérifier » et la grappe est proposée.
- Positions des zones et des poses : en fractions de la page entière, comme partout ailleurs.
- Supprimer ou recadrer une page efface ses `PageReadings` en même temps que ses zones.

## 7. Moteur de reconnaissance de texte

**Décidé le 04/12/2026 : ML Kit** (`google_mlkit_text_recognition`). Le package s'ajoute à la brique 7a.
À vérifier à ce moment-là : modèles embarqués dans l'appli, sans téléchargement par les services Google Play.
Sous Windows, la lecture automatique est désactivée et la saisie reste manuelle. Comparatif conservé pour mémoire :

| | ML Kit (`google_mlkit_text_recognition`) | Tesseract |
| --- | --- | --- |
| Sur l'appareil, hors connexion | oui | oui |
| Nature | petit modèle d'apprentissage automatique embarqué, **non génératif** | moteur classique, données de langue |
| Japonais | oui (modèle japonais à embarquer) | oui (fichier `jpn`, volumineux) |
| Précision sur des notices | meilleure en général | correcte sur un texte net, plus fragile |
| Windows | **non** (Android et iOS seulement) | possible, mais le package Flutter est à vérifier |
| Poids dans l'appli | quelques Mo par écriture | données de langue de plusieurs dizaines de Mo |

Points à garder en tête :
- les **codes** se lisent sans le japonais : on peut ne lire que l'alphabet latin et les chiffres en V1 ;
- le **repérage des cases** (étape 2) n'a pas besoin du moteur de texte. On peut le faire en Dart avec le
  package `image`, déjà présent, ce qui évite d'ajouter OpenCV.

Eric a validé ML Kit comme exception au « sans IA » (modèle embarqué, non génératif, sur l'appareil).

## 8. Découpage proposé

Comme pour la brique 6, chaque sous-brique se lance sur la tablette, se termine par un `flutter analyze` propre
et un commit, et Eric valide avant de passer à la suivante.

- **7a — Moteur et numéros d'étape** : choix du moteur, préparation des pages (avec le redressement des photos),
  lecture des numéros d'étape, zones proposées dans l'écran 2b. Profil Platz codé en dur à ce stade.
- **7b — Tableau des couleurs** : lecture du tableau, validation par Eric, repères de référence enregistrés,
  pastilles créées dans la palette (détail en 8.1).
- **7c — Codes près des pièces** : repérage des pièces et des cases couleur, séparation des repères collés,
  association, poses pré-placées dans l'écran 4 avec validation.
- **7d — Profils et calibrage** : table `ManualProfiles`, dialogue de calibrage, profil mémorisé par marque.

### 8.1 Le tableau des couleurs, référence de la lecture (décidé avec Eric le 04/12/2026)

Le tableau des couleurs validé sert de **référence** pour toute la suite de la lecture : la 7c ne cherche près
des pièces que les repères qu'il contient.

0. **Choix de la page et du format** (ajouté avec Eric le 05/12/2026) : avant la lecture, Eric touche la
   page qui porte le tableau parmi les vignettes de la notice, et choisit le format de notice : Platz / NuNu
   (cases noires numérotées, Mr. Color) ou Tamiya (codes écrits en clair, X-1, XF-16, TS-100, sous « Paints
   required » en page 1). Le format est proposé d'après la marque de la maquette. Pour Platz, « Chercher dans
   toute la notice » reste possible. Chez Tamiya, tout le texte de la page est lu et les codes relevés colonne
   par colonne ; un code entre parenthèses (« (X-18) » sous TS-29) est une variante, gardée comme autre code de
   la ligne au-dessus. C'est un premier pas vers les profils de notice de la 7d.
1. **Lecture du tableau** : sur la page qui le porte (page 2 chez Platz/NuNu), on repère les cases des codes
   (même style que les repères posés près des pièces : petit carré noir plein et chiffre blanc pour Mr. Color),
   on lit le code de chaque ligne, et on garde la colonne du profil (Mr. Color). Les codes des autres colonnes
   sur la même ligne (Aqueous `H`n, Model Master nnnn) sont gardés pour information. Le tableau est encadré
   sur la page.
2. **Validation par Eric** (écran « Tableau des couleurs », ouvert depuis l'écran 2 par le bouton de la
   section « Couleurs de la notice ») : à gauche le tableau sur sa page, chaque ligne encadrée (pointillé
   orange « à vérifier », trait gris une fois validée) ; à droite une ligne par couleur avec le code tel
   qu'imprimé, la peinture du catalogue trouvée (`28` → `C28`, sinon « hors catalogue ») et les autres
   codes lus. Eric valide une ligne ou tout le tableau, corrige un code, ajoute ou retire une ligne (retrait
   annulable) ; un code non lu reste « à vérifier » tant qu'il n'est pas saisi. Si la lecture échoue, il
   saisit le tableau à la main (une couleur ajoutée à la main va directement dans la palette).
3. **Repères de référence** : à la validation, chaque code est enregistré avec son style et sa **taille
   mesurée** sur la page (fraction de la hauteur de page). Ce sont ces mesures que la 7c utilise pour chercher
   les repères près des pièces, au lieu de tailles devinées par le profil.
4. **Pastilles** : chaque ligne validée devient une pastille de la palette (`manualCode`, `manualPaintId` si le
   code est au catalogue), avec la proposition de peinture existante (même référence en stock, sinon
   équivalent, sinon manquante).

Ce que le tableau apporte à la 7c :
- **liste fermée des codes** : un nombre en case qui n'est pas dans le tableau (numéro de décalcomanie, cote)
  est écarté ;
- **taille exacte du repère**, mesurée sur le tableau ;
- **séparation des repères collés** : « C833 » se coupe en `C8` + `33` d'autant plus sûrement que `33` est un
  code du tableau ;
- **rattachement direct** d'un repère trouvé près d'une pièce à sa pastille.

Règle : la 7c ne pose rien tant que le tableau n'est pas validé par Eric. Relancer la lecture du tableau ne
remplace que les lignes non validées.

7a peut se faire tout de suite après 6c, puisque les zones de la brique 4 existent déjà. 7c dépend de 6a
(pose des pastilles), déjà validée.

## 9. Critères d'acceptation (notice Platz de référence)

- Numéros d'étape : toutes les étapes trouvées, zones à retoucher sur moins d'une étape sur cinq.
- Tableau des couleurs : les 12 codes Mr. Color lus, sans faute sur au moins 11.
- Poses : au moins 80 % des pièces avec code couleur pré-placées, et au moins 90 % des associations justes ;
  la notice entière vérifiée en moins de 10 min.
- Tout fonctionne en mode avion. Moins de 5 s par page sur la tablette.
- Une correction d'Eric survit à une nouvelle lecture.
- Calibrer une notice inconnue prend moins de 2 min.

## 10. Questions ouvertes

- [x] Moteur de texte : ML Kit (04/12/2026).
- [x] Mr. Color ajouté au catalogue de départ (marque « Mr. Hobby », gamme « Mr. Color », 12 codes de la notice
      Platz, migration 8 → 9). Les autres codes seront ajoutés au fil des notices. Le profil Platz traduit
      `28` en `C28`.
- [ ] Couleurs de zone (sans pièce) : pose libre sur la page, ou rattachée à la pièce la plus proche ?
- [ ] Mélanges (« 04+09 », « 2:1 ») : hors V1 ?
- [ ] Décalcomanies : on les ignore en V1 ?
- [ ] Ordre : 7a avant ou après la brique 8 (Achats) ?

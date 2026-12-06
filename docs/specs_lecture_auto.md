# ScaleShade — Spec brique 7 : lecture automatique de la notice

Déc. 5, 2026 · @Eric · statut : **en cours** (7a et 7b validées, 7c-1 en cours ; cas Revell ajouté le 05/12/2026 ; ordre du parcours et grappes revus le 06/12/2026 ; détecteur entraînable prévu après la brique 7, §7.1, 06/12/2026)

Complète `docs/specs.md` (parcours 1, points 6 à 8) et `CLAUDE.md` (plan V1, brique 7). Les décisions
déjà prises ne sont pas rediscutées ici : lecture automatique dès la V1, sur l'appareil, sans IA générative ni
connexion, toujours corrigeable à la main ; détection des numéros d'étape faite en brique 7 avec le même
moteur que le reste. Les reprises de code qu'impose le cas Revell sont listées dans `CLAUDE.md`
(« Reprises à faire pour Revell »).

## 1. Objectif

À partir des pages déjà importées (brique 3), l'appli **propose** :

1. les **zones d'étape**, à partir des numéros d'étape imprimés (écran 2b, en complément des zones manuelles
   de la brique 4) ;
2. les **couleurs demandées**, à partir du tableau des couleurs (écran 2), qui deviennent des pastilles ;
3. les **poses pré-placées**, à partir des codes couleur imprimés à côté des pièces à chaque étape (écran 4),
   en pointillé orange « à vérifier ».

Eric vérifie et corrige toujours : une proposition n'est jamais tenue pour juste tant qu'il ne l'a pas validée.

**Ordre dans le parcours (revu avec Eric le 06/12/2026)** : le tableau des couleurs d'abord, puis les **grappes**
(étape commune à toutes les marques, voir §4 point 7), puis les numéros d'étape et les poses. La détection des
étapes ne dépend pas du tableau ; les poses dépendent du tableau validé et s'appuient sur les grappes déclarées.

Les **décalcomanies sont ignorées en V1** (décidé le 05/12/2026) : leurs repères sont reconnus seulement pour
être écartés.

## 2. Ce qu'on lit sur une notice (cas de référence)

### 2.1 Platz / NuNu — grappes à lettres, couleurs en numéros

Notice Platz/NuNu, Audi R8 LMS GT3 au 1/24, 10 pages, scannées sans texte :

| Repère | Aspect | Exemple |
| --- | --- | --- |
| Étape | grand carré noir avec numéro blanc, suivi d'un titre | **1** Chassis Assembly |
| Pièce | lettre de grappe + numéro, en gras | `B28`, `C14`, `D1` |
| Couleur | numéro blanc dans un petit carré noir plein, collé à droite ou sous la pièce | ■28 |
| Décalcomanie | numéro dans un cercle (ignoré en V1) | ㉔ |
| Tableau des couleurs | page 2 : Mr. Color ■n / Aqueous Hn / Model Master nnnn, noms en japonais | ■28 = H18 = 4681 |

Les noms de couleurs sont en japonais, mais les **codes** suffisent : c'est eux qui servent de point d'appui
(specs.md). Prototype rapide sur les pages 2 et 4 : les associations pièce → couleur trouvées sont justes,
mais à peu près une pièce sur deux est manquée quand la case touche le repère (« C8■33 »). La vérification
par Eric reste donc au cœur du parcours.

Tamiya (format ajouté en 7b) : codes écrits en clair (X-1, XF-16, TS-100) sous « Paints required » en page 1.

### 2.2 Revell — pièces numérotées à la suite, couleurs en lettres

Notice Revell 07242, Shelby Mustang GT 350 H, 11 pages, PDF scanné, textes en une vingtaine de langues :

| Repère | Aspect | Exemple |
| --- | --- | --- |
| Étape | grand chiffre détouré (contour, intérieur blanc) en haut à gauche d'un cadre, suivi de pictos (colle, décalcomanie, « 2x ») | **7** |
| Pièce plastique | numéro dans un cercle, relié à la pièce par un trait | ㉖ |
| Pièce chromée | numéro dans un triangle | △83 |
| Pièce transparente | numéro dans un carré | [60] |
| Sous-ensemble | grand numéro gras sans cadre, pointé sur un dessin : résultat d'une étape précédente, **pas une pièce** | **3** |
| Couleur | lettre dans un « drapeau » (case à contour + chevron) dont la pointe vise la pièce dessinée | A< |
| Décalcomanie | case « DECAL n » (ignorée en V1) | DECAL 24 |
| Pneus | lettre T dans un cercle (vinyle, hors grappe) | Ⓣ |
| Tableau des couleurs | page 4 : lettres A à N ; sous chaque lettre, le nom en plusieurs langues, le code Revell en fin de 1re ligne ; un mélange possible | A = 99 ; J = 50 % 302 + 50 % 378 |
| Plan des pièces | page 5 : toutes les pièces avec leur numéro (1 à 94), groupées par grappe (groupes séparés par des pointillés, sans nom de grappe) ; pièces inutilisées sur fond gris | 54, 55, 85 grisées |
| Vue de pose des décalcomanies | page 11 : grand cadre numéroté **26** comme une étape (numéro en double avec l'étape 26 de la page 10), ne contient que des cases DECAL | — |

Ce qui change par rapport à Platz :
- **pas de lettre de grappe** : une pièce n'est qu'un numéro, unique dans la maquette ;
- **couleurs désignées par une lettre**, propre à la notice, traduite en code Revell par le tableau de la
  page 4 : pas de confusion possible avec les numéros de pièce ;
- **un nombre peut avoir quatre rôles** (étape, pièce, sous-ensemble, décalcomanie) : seul le style du repère
  les distingue ;
- **le drapeau couleur vise le dessin**, pas le numéro de pièce : l'association passe par le point visé ;
- **un mélange** dès cette notice (J), donc les mélanges sont traités en V1 (voir §6) ;
- **un plan des pièces** donne la liste de toutes les pièces existantes : précieux pour contrôler les lectures ;
- **un numéro d'étape en double** (page 11) : le cas « numéro en double → zone incertaine » se présente dès
  cette notice.

## 3. Profil de notice

Un profil décrit les conventions d'une marque. L'algorithme, lui, ne contient aucune règle propre à une marque.
ML Kit ne se ré-entraîne pas : c'est par les profils que la lecture s'enrichit d'une nouvelle marque.

| Champ | Rôle | Exemple Platz | Exemple Revell |
| --- | --- | --- | --- |
| `name` | nom affiché | « Platz / NuNu » | « Revell » |
| `stepMarker` | style + motif des numéros d'étape | case pleine inversée, `^\d{1,2}$`, grande | chiffre détouré, `^\d{1,2}$`, grand, coin haut gauche d'un cadre |
| `partNumbering` | façon de numéroter les pièces | `lettered` (grappe + numéro) | `sequential` (numéro seul) |
| `partMarkers` | style(s) + motif des repères de pièce, avec le type de pièce | texte libre, `^[A-Z]\d{1,3}$` | cercle → plastique, triangle → chromée, carré → transparente ; `^\d{1,3}$` |
| `ignoredMarkers` | repères à écarter pour ne pas les prendre pour des pièces | numéro cerclé (décalcomanie) | grand nombre gras sans cadre (sous-ensemble) ; case « DECAL n » |
| `colorMarker` | style + motif des codes couleur près des pièces | case pleine inversée, `^\d{1,3}$`, petite | drapeau (case + chevron), `^[A-Z]$` |
| `colorCodeFormat` | traduit le repère lu en code catalogue | `28` → `C28` (Mr. Color) | lettre → code via le tableau (`A` → `99`) |
| `paintBrand` | marque et gamme des codes cités | Mr. Hobby / Mr. Color | Revell / Email Color |
| `association` | où chercher la pièce d'une couleur | nom au-dessus, dessous, à gauche ou à droite ; distance max | pointe du chevron → pièce dont le trait aboutit le plus près du point visé |
| `colorTable` | comment lire le tableau des couleurs | colonne de cases noires (Mr. Color) | blocs par lettre ; code = dernier nombre de la 1re ligne ; mélange « n % code + n % code » |
| `partsMap` | page du plan des pièces (facultatif) | — | page 5 ; fond gris = pièce inutilisée |

**`partNumbering` à élargir (décidé le 06/12/2026)** : les marques numérotent leurs pièces de façons
différentes. Au-delà de `lettered` et `sequential`, prévoir au moins le numéro suivi de la lettre (`28B`) et la
numérotation qui repart à 1 sur chaque grappe sans lettre imprimée près des pièces (grappe déduite de la zone
tracée ou de l'étape). Valeurs exactes à fixer en 7d, après essai sur une vraie notice.

Les styles possibles : texte libre, chiffre détouré, case pleine inversée (blanc sur noir), case à contour,
drapeau (case à contour + chevron), cercle, triangle. Les tailles sont exprimées **en fraction de la hauteur de
page**, puisque les pages sont des JPEG d'au plus 2400 px de côté et non des scans à résolution fixe.

État du code au 05/12/2026 : un premier pas existe avec `ColourCodeProfile` (Platz, Tamiya) pour le tableau des
couleurs. Une maquette d'une autre marque prend aujourd'hui le profil Platz : à corriger (profil Revell, et
demander le format pour une marque inconnue).

Il y a deux façons d'obtenir un profil :
- **profils fournis** : Platz/NuNu, Tamiya et Revell au départ (Revell à régler sur la notice 07242), puis
  chaque marque ajoutée seulement après un essai sur une vraie notice ;
- **calibrage** sur une notice inconnue : Eric entoure au stylet un exemple de chaque type de repère, l'appli
  en déduit le style, la taille et le motif, montre aussitôt le résultat sur la page, puis enregistre le profil.
  Le calibrage demande aussi si les pièces portent une lettre de grappe (`partNumbering`) et, s'il y en a un,
  quelle page est le plan des pièces.

Le profil choisi est mémorisé par marque de maquette (`Kits.manufacturer`) et proposé d'office à la maquette
suivante de la même marque.

## 4. Chaîne de traitement

Le traitement tourne en tâche de fond (`Isolate`), page par page, avec une progression et un bouton Annuler.
Rien ne passe par le réseau.

1. **Préparation de la page** : JPEG en niveaux de gris, puis seuillage automatique (Otsu). Le redressement des
   photos prises de biais se fait ici avant tout le reste (fait en 7a).
2. **Repérage des formes** (case pleine, case à contour, drapeau, cercle, triangle) : on cherche les taches
   d'encre sur toute la page, y compris celles imbriquées dans un cadre d'étape, puis on filtre par taille et
   proportions. Pour une case pleine : cadre encré à plus de 90 % et fond partiellement blanc (des chiffres
   dedans), intérieur lu en inversé. Pour un drapeau : case à contour prolongée d'un chevron, dont on retient la
   pointe (point visé). Pour un cercle ou un triangle : contour fermé de la bonne forme. On ne garde ensuite que
   les caractères qui respectent le motif du profil.
3. **Texte libre** : reconnaissance de texte sur la page, puis on garde les mots qui correspondent aux motifs
   du profil. Les repères de `ignoredMarkers` sont écartés.
4. **Repères collés** : quand on lit `C833`, on cherche une case couleur qui chevauche le mot et on coupe le
   mot à cet endroit (`C8` + `33`).
5. **Numéros d'étape → zones** : chaque numéro trouvé ouvre une zone qui s'étend jusqu'au cadre qui l'entoure,
   s'il y en a un, sinon jusqu'au numéro suivant. Les numéros manquants ou en double rendent la zone incertaine.
   Quand les étapes sont encadrées (Revell), le cadre suffit à faire la zone, même si le chiffre détouré est mal
   lu : on le déduit alors de l'ordre des cadres, en « à vérifier ». Un cadre qui ne contient ni pièce ni
   couleur (vue de pose des décalcomanies) est proposé comme zone incertaine, qu'Eric peut supprimer.
6. **Tableau des couleurs** : on repère la page et les lignes ou blocs du tableau, puis on applique la règle
   du profil. Chaque ligne donne un **repère** (tel qu'imprimé près des pièces : `28`, `A`) et un **code
   catalogue** (`C28`, `99`). Un mélange donne une seule couleur demandée, marquée comme mélange (voir §6).
   Détail et validation en §8.1.
7. **Grappes et plan des pièces** : faits à l'étape « Grappes » du parcours, avant les étapes et les poses, pour
   **toutes les marques** (décidé le 06/12/2026). Eric déclare chaque grappe : nom (lettre imprimée ou nom libre),
   nombre de pièces, nombre d'exemplaires, zone facultative sur le plan des pièces. Si le profil a un plan des
   pièces, on lit tous les numéros de la page, ce qui donne la liste des
   pièces existantes ; les pièces sur fond gris sont marquées inutilisées. **Décidé le 05/12/2026 :** les
   grappes sont **tracées à la main par Eric** sur cette page, avec l'outil de zones de la brique 4 (un groupe
   de pointillés = une grappe) ; chaque numéro situé dans une zone est rattaché à cette grappe. Pas de
   détection automatique des pointillés en V1.
8. **Couleur de chaque pièce** : selon `association`, soit pour chaque repère couleur on prend le nom de pièce
   voisin dans les directions prévues (Platz), soit pour chaque drapeau on prend la pièce dont le trait de
   rappel aboutit le plus près du point visé (Revell), la pose étant placée au point visé. Plusieurs couleurs sur
   une même pièce sont possibles. Seuls les repères du tableau validé comptent (liste fermée).
   **Couleur sans pièce (décidé le 05/12/2026, provisoire)** : une couleur qui ne se rattache à aucune pièce
   (case reliée au dessin par un trait, sans nom de pièce) est **posée librement sur la page**, à l'endroit lu,
   sans pièce, en « à vérifier ». Sa règle de validation (attribuer une pièce ou non) sera décidée à l'usage.
9. **Indice de confiance** pour chaque proposition : confiance de la lecture, respect du motif, distance entre
   pièce et couleur, cohérence avec le reste (repère présent dans le tableau, lettre de grappe déclarée ou
   numéro présent dans le plan des pièces, pièce non marquée inutilisée).

## 5. Écrans (maquettes existantes)

Pas de nouvel écran principal. On remplit les états « à vérifier » déjà prévus dans `docs/screens.md`.

| Écran | Ce qui change |
| --- | --- |
| 2 Notice | bouton « Lire la notice » (choix ou calibrage du profil) ; tableau des couleurs encadré sur la page ; liste des couleurs lues à droite, lignes incertaines en « à vérifier » (`#FBEBD9`) ; sur la page du plan des pièces, outil « Tracer une grappe » et numéros lus surlignés |
| 2b Découpage | zones proposées ; zone incertaine en pointillé ; outils Tracer / Fusionner / Couper / Supprimer inchangés |
| 3 Palette | les couleurs lues créent les pastilles (`manualCode`, `manualPaintId` si le code est au catalogue) ; la proposition de peinture existante (`palette_review.dart`) s'applique ; un mélange s'affiche avec ses composants |
| 4 Pastilles | poses pré-placées en contour pointillé orange ; un toucher valide, un glisser déplace, la corbeille supprime ; bouton « Tout valider pour cette étape » ; une couleur sans pièce apparaît comme une pose libre |
| nouveau dialogue | Calibrage : 3 consignes (« Entoure un numéro d'étape / une pièce / un code couleur »), question « Les pièces ont-elles une lettre de grappe ? », choix de la page du plan des pièces, aperçu, Enregistrer |

Dès qu'Eric touche ou déplace une proposition, elle devient une donnée à lui.

## 6. Données (drift)

On s'appuie sur les tables existantes. Le moins de nouveautés possible.

**Déjà en place (7a, 7b) :** `StepZones.isProposed`, `PageReadings` (`pageId`, `readAt`, `resultJson`),
`ColourTableRows` (lignes du tableau, `swatchId` null = « à vérifier »).

**À ajouter** (migrations, `schemaVersion` + 1 à chaque fois) :
- `ColourTableRows` : le **repère imprimé** (`A`, `28`), distinct du `code` catalogue (`99`, `C28`).
- `PaletteSwatches.isProposed`, `Placements.isProposed` : booléen, `false` par défaut ; une proposition validée
  ou modifiée passe à `false`. `Placements.confidence`, `PaletteSwatches.confidence` : réel nullable (tri
  « à vérifier d'abord »).
- `Parts.isUnused` : booléen, `false` par défaut (pièce grisée sur le plan des pièces).
- `Sprues` : zone tracée sur la page du plan des pièces (page + rectangle, nullables), nom donné par Eric pour
  les grappes sans lettre, nombre d'exemplaires dans la boîte (06/12/2026).
- 7d : `ManualProfiles` (`id`, `name`, `rulesJson`, `isBuiltIn`) et `Kits.manualProfileId` (nullable).

**Règles :**
- Relancer la lecture ne remplace **que** les éléments proposés. Ce qu'Eric a validé ou saisi n'est jamais
  touché.
- Une pose proposée exige une pièce, **sauf une couleur sans pièce**, posée librement (§4, point 8) :
  `Placements.partId` est aujourd'hui non nul, à rendre nullable si la pose libre doit être enregistrée
  (à valider avec Eric au début de 7c-2). Pour les autres poses, le comportement actuel s'applique (pièce
  créée à la première pose).
  - `partNumbering = lettered` : si la lettre de grappe n'est pas déclarée (`Sprues`), la pose est marquée
    « à vérifier » et la grappe est proposée.
  - `partNumbering = sequential` : la pièce est identifiée par son seul numéro. Sa grappe vient des zones
    tracées par Eric sur le plan des pièces. Une pose n'est « à vérifier » pour cette raison que si le numéro
    est absent du plan, ou si la pièce y est marquée inutilisée. Tant que les grappes ne sont pas tracées, les
    pièces restent sans grappe (`Parts.sprue` vide), sans bloquer la lecture (cas de repli : dans le parcours,
    l'étape Grappes précède la lecture des poses).
- **Mélanges (décidé le 05/12/2026)** : ex. Revell J = 50 % 302 + 50 % 378. Une seule pastille,
  `manualCode` = « 302 + 378 (50/50) », sans `manualPaintId`, marquée « à vérifier ». **Pas de lien avec le
  stock en V1** ; la liste d'achats reprend les composants à la main.
- **Codes absents du catalogue** (cas de Revell aujourd'hui) : la pastille garde le code lu en `manualCode`,
  sans `manualPaintId`. Elle se reliera au catalogue après sa reconstruction.
- Positions des zones et des poses : en fractions de la page entière, comme partout ailleurs.
- Supprimer ou recadrer une page efface ses `PageReadings` en même temps que ses zones.

## 7. Moteur de reconnaissance de texte

**Décidé le 04/12/2026 : ML Kit** (`google_mlkit_text_recognition`), modèle latin embarqué (hors connexion),
en place depuis la 7a. Sous Windows, la lecture automatique est désactivée et la saisie reste manuelle.
Comparatif conservé pour mémoire :

| | ML Kit (`google_mlkit_text_recognition`) | Tesseract |
| --- | --- | --- |
| Sur l'appareil, hors connexion | oui | oui |
| Nature | petit modèle d'apprentissage automatique embarqué, **non génératif** | moteur classique, données de langue |
| Japonais | oui (modèle japonais à embarquer) | oui (fichier `jpn`, volumineux) |
| Précision sur des notices | meilleure en général | correcte sur un texte net, plus fragile |
| Windows | **non** (Android et iOS seulement) | possible, mais le package Flutter est à vérifier |
| Poids dans l'appli | quelques Mo par écriture | données de langue de plusieurs dizaines de Mo |

Points à garder en tête :
- les **codes** se lisent sans le japonais : on ne lit que l'alphabet latin et les chiffres en V1 ;
- le **repérage des formes** (étape 2) n'a pas besoin du moteur de texte : il se fait en Dart avec le package
  `image`, sans OpenCV ;
- les **petites cases** sont agrandies et lues sur une planche (`contactSheet`), sinon ML Kit lit mal ;
- les **chiffres détourés** des étapes Revell risquent d'être mal lus : d'où le repli sur l'ordre des cadres ;
- ML Kit ne se ré-entraîne pas : l'enrichissement se fait par les profils, pas par le modèle.

Eric a validé ML Kit comme exception au « sans IA » (modèle embarqué, non génératif, sur l'appareil).

### 7.1 Détecteur de repères entraînable (prévu le 06/12/2026, après la brique 7)

**Constat.** Le repérage des formes (§4, étape 2) repose sur des règles écrites en Dart, réglées marque par
marque à travers les profils. Chaque nouvelle marque ou nouveau style de repère demande du code ou un
calibrage. Le prototype Platz manque déjà une pièce sur deux quand la case touche le repère.

**Idée.** Confier le **repérage** à un petit détecteur d'objets entraîné sur des pages de notice (famille YOLO,
modèle « nano » : YOLO11n ou YOLO26n), et garder ML Kit pour **lire** le texte dans les boîtes trouvées. Le
détecteur est ré-entraîné sur le PC et livré avec les versions de l'appli : il s'améliore au fil des notices
traitées, ce que ML Kit ne permet pas.

| | Règles actuelles (Dart) | Détecteur YOLO |
| --- | --- | --- |
| Nature | code écrit à la main | petit modèle embarqué, **non génératif** (même statut que ML Kit) |
| Nouvelle marque | profil à écrire ou calibrage | rien si le style ressemble à un style connu, sinon quelques notices annotées |
| Mise à jour | modifier le code | ré-entraîner, livrer le nouveau fichier `.tflite` avec la version |
| Poids | nul | quelques Mo (modèle quantifié int8) |
| Windows | possible | non (comme ML Kit) : lecture automatique désactivée, inchangé |
| Démarrage | immédiat | demande des pages annotées (ordre de grandeur : 10 à 20 notices) |

**Ce que le détecteur remplace** : l'étape 2 de la chaîne (repérage des formes) et la partie « style + taille »
des profils (`stepMarker`, `partMarkers`, `colorMarker`, `ignoredMarkers`). **Ce qu'il ne remplace pas** : la
lecture du texte (ML Kit), les motifs (`^[A-Z]\d{1,3}$`…), la liste fermée du tableau validé (§8.1),
l'association pièce ↔ couleur (`association`, géométrie), les zones d'étape, la validation par Eric.

**Classes à détecter** (première liste, à confirmer sur les données) :

| Classe | Exemple Platz | Exemple Revell |
| --- | --- | --- |
| `step_number` | carré noir + numéro blanc | chiffre détouré |
| `step_frame` | — | cadre d'étape |
| `part_label` | `B28` | numéro en cercle, triangle ou carré (type de pièce en attribut ou en classes séparées, à trancher) |
| `colour_marker` | ■28 | drapeau `A<` |
| `flag_tip` | — | pointe du chevron (point visé) |
| `decal_marker` | numéro cerclé | case « DECAL n » |
| `subassembly` | — | grand numéro gras sans cadre |

Les décalcomanies et sous-ensembles sont détectés pour être **écartés**, comme aujourd'hui.

**Intégration.** Le détecteur est branché derrière la même interface que le repérage actuel : la suite de la
chaîne (étapes 3 à 9) ne change pas. Les pages font jusqu'à 2400 px : elles sont découpées en tuiles qui se
chevauchent (taille à régler), sinon les petites cases sont perdues. Plugin Flutter : `ultralytics_yolo`
(officiel) ou `flutter_vision`, à choisir à l'essai. Les règles actuelles restent dans le code comme **repli**
(appareil sans accélération, modèle absent) et comme point de comparaison.

**Données d'entraînement : les corrections d'Eric.** Chaque proposition validée ou corrigée est une boîte
étiquetée sur une page. Un export les sort au format YOLO (une image par page ou par tuile, un fichier texte de
boîtes `classe cx cy l h` en fractions de la page, ce que l'appli stocke déjà). Règles de l'export :
- une page n'est exportée que si Eric l'a **entièrement vérifiée** (bouton ou statut de page à prévoir) : un
  repère oublié sur une page exportée apprendrait au modèle à l'ignorer ;
- seules les boîtes validées par Eric sont exportées, jamais les propositions non vérifiées ;
- l'export est un fichier `.zip` partagé par le menu de partage Android, pour l'entraînement sur le PC
  (Ultralytics, Python) ;
- les notices restent chez Eric : usage personnel, pas de diffusion des pages.

**Modèles génératifs (Gemma 4, Gemini Nano) : écartés pour le repérage.** Ils localisent mal de petits repères
sur une grande page, pèsent plusieurs Go (Gemma 4 E2B : environ 2,6 Go), s'entraînent difficilement, et Gemini
Nano n'existe que sur une liste d'appareils, sans ré-entraînement possible. Ils reviendraient aussi sur la
décision « sans IA générative ». **Reste ouvert** : un modèle génératif uniquement pour lire le tableau des
couleurs (blocs Revell multilingues, mélanges), à rediscuter avec Eric si la lecture à règles du tableau
s'avère trop fragile.

## 8. Découpage et avancement

Chaque sous-brique se lance sur la tablette, se termine par un `flutter analyze` propre et un commit, et Eric
valide avant de passer à la suivante. La brique 7 est terminée **avant** la brique 8 (Achats).

- **7a — Moteur et numéros d'étape** (validée le 04/12/2026, cas Platz) : ML Kit, préparation des pages,
  redressement des photos de biais, numéros d'étape, zones proposées dans l'écran 2b. **Reste pour Revell** :
  chiffres détourés dans des cadres, repli sur l'ordre des cadres, cadre de décalcomanies incertain.
- **7b — Tableau des couleurs** (validée le 05/12/2026, Platz et Tamiya) : choix de la page et du format,
  lecture, validation par Eric, repères de référence, pastilles (détail en 8.1). **Reste pour Revell** : profil
  Revell (blocs à lettres), repère imprimé distinct du code, mélanges, codes absents du catalogue.
- **7c — Codes près des pièces** (en cours) : 7c-1 lecture des pièces et des repères couleur, aperçu sur
  l'écran Pastilles sans rien créer ; 7c-2 poses proposées « à vérifier », toucher pour valider, glisser,
  corbeille, « Tout valider pour cette étape », poses libres sans pièce. **À intégrer pour Revell** : mode
  `sequential`, formes cercle / triangle / carré, drapeaux et point visé. Le plan des pièces passe à l'étape Grappes ci-dessous.
- **Grappes — étape commune** (décidée le 06/12/2026, à faire avant la 7c-2) : reprend la reprise Revell n° 5 de
  `CLAUDE.md` et l'étend à toutes les marques : déclaration (nom, nombre de pièces, exemplaires), zones tracées
  sur le plan des pièces (outil « Tracer une grappe »), lecture des numéros du plan et des pièces inutilisées.
- **7d — Profils et calibrage** : table `ManualProfiles`, profils fournis Platz, Tamiya et Revell, dialogue de
  calibrage, profil mémorisé par marque.
- **7e — Export des données d'entraînement** (ajouté le 06/12/2026, après la 7c-2, petite brique) : statut
  « page entièrement vérifiée », export `.zip` au format YOLO des pages vérifiées (§7.1). Rien ne change dans la
  lecture : on commence simplement à accumuler des exemples à chaque notice traitée.
- **Après la brique 7 — détecteur entraînable** (§7.1) : premier entraînement sur le PC dès qu'il y a assez de
  pages vérifiées, intégration derrière l'interface du repérage, comparaison avec les règles sur les notices de
  référence. Le détecteur n'est activé par défaut que s'il fait au moins aussi bien (§9).
- **Après la brique 7 — reconstruction du catalogue** : ajout de Revell Email Color (et d'autres marques au fil
  des notices) ; sources dans le projet claude.ai (`specs/SOURCES_catalogue_peintures.md`).

### 8.1 Le tableau des couleurs, référence de la lecture (décidé avec Eric le 04/12/2026)

Le tableau des couleurs validé sert de **référence** pour toute la suite de la lecture : la 7c ne cherche près
des pièces que les repères qu'il contient.

0. **Choix de la page et du format** (ajouté avec Eric le 05/12/2026) : avant la lecture, Eric touche la
   page qui porte le tableau parmi les vignettes de la notice, et choisit le format de notice : Platz / NuNu
   (cases noires numérotées, Mr. Color), Tamiya (codes écrits en clair, X-1, XF-16, TS-100, sous « Paints
   required » en page 1) ou **Revell** (à ajouter : blocs par lettre, page 4). Le format est proposé d'après la
   marque de la maquette ; une marque sans format connu doit le faire choisir, pas prendre Platz d'office. Pour
   Platz, « Chercher dans toute la notice » reste possible. Chez Tamiya, tout le texte de la page est lu et les
   codes relevés colonne par colonne ; un code entre parenthèses (« (X-18) » sous TS-29) est une variante,
   gardée comme autre code de la ligne au-dessus.
1. **Lecture du tableau** : sur la page qui le porte, on repère les repères des codes (même style que près des
   pièces : petit carré noir plein et chiffre blanc pour Mr. Color ; lettre dans un drapeau pour Revell), on lit
   le code de chaque ligne ou bloc, et on garde la colonne du profil. Les codes des autres colonnes sur la même
   ligne (Aqueous `H`n, Model Master nnnn) sont gardés pour information. Chez Revell, le code est le dernier
   nombre de la 1re ligne du bloc (« aluminium, metallic 99 ») ; un bloc « 50 % … + 50 % … » est un mélange.
   Le tableau est encadré sur la page.
2. **Validation par Eric** (écran « Tableau des couleurs », ouvert depuis l'écran 2 par le bouton de la
   section « Couleurs de la notice ») : à gauche le tableau sur sa page, chaque ligne encadrée (pointillé
   orange « à vérifier », trait gris une fois validée) ; à droite une ligne par couleur avec le repère tel
   qu'imprimé, le code, la peinture du catalogue trouvée (`28` → `C28`, sinon « hors catalogue ») et les autres
   codes lus. Eric valide une ligne ou tout le tableau, corrige un code, ajoute ou retire une ligne (retrait
   annulable) ; un code non lu reste « à vérifier » tant qu'il n'est pas saisi. Si la lecture échoue, il
   saisit le tableau à la main (une couleur ajoutée à la main va directement dans la palette).
3. **Repères de référence** : à la validation, chaque repère est enregistré avec son style et sa **taille
   mesurée** sur la page (fraction de la hauteur de page). Ce sont ces mesures que la 7c utilise pour chercher
   les repères près des pièces, au lieu de tailles devinées par le profil.
4. **Pastilles** : chaque ligne validée devient une pastille de la palette (`manualCode`, `manualPaintId` si le
   code est au catalogue), avec la proposition de peinture existante (même référence en stock, sinon
   équivalent, sinon manquante). Mélange : voir §6.

Ce que le tableau apporte à la 7c :
- **liste fermée des repères** : un nombre en case ou une lettre en drapeau qui n'est pas dans le tableau
  (numéro de décalcomanie, cote) est écarté ;
- **taille exacte du repère**, mesurée sur le tableau ;
- **séparation des repères collés** : « C833 » se coupe en `C8` + `33` d'autant plus sûrement que `33` est un
  repère du tableau ;
- **rattachement direct** d'un repère trouvé près d'une pièce à sa pastille.

Règle : la 7c ne pose rien tant que le tableau n'est pas validé par Eric. Relancer la lecture du tableau ne
remplace que les lignes non validées.

## 9. Critères d'acceptation

**Notice Platz de référence :**
- Numéros d'étape : toutes les étapes trouvées, zones à retoucher sur moins d'une étape sur cinq.
- Tableau des couleurs : les 12 codes Mr. Color lus, sans faute sur au moins 11.
- Poses : au moins 80 % des pièces avec code couleur pré-placées, et au moins 90 % des associations justes ;
  la notice entière vérifiée en moins de 10 min.

**Notice Revell 07242 :**
- Étapes : les 27 étapes trouvées (pages 6 à 10) ; le cadre « 26 » de la page 11 signalé comme incertain.
- Tableau des couleurs : les 14 lettres A à N lues avec leur code, J reconnue comme mélange 302 + 378.
  Tant que Revell n'est pas au catalogue, les pastilles restent sans peinture liée, ce n'est pas un échec.
- Plan des pièces : les numéros lus sans faute sur au moins 95 %, les 3 pièces grisées marquées inutilisées ;
  grappes tracées à la main et pièces rattachées en moins de 3 min.
- Aucun numéro de sous-ensemble ni de décalcomanie pris pour une pièce.
- Poses : mêmes seuils que Platz (80 % pré-placées, 90 % justes).

**Commun :**
- Tout fonctionne en mode avion. Moins de 5 s par page sur la tablette.
- Une correction d'Eric survit à une nouvelle lecture.
- Le cas Platz reste juste après les reprises pour Revell (tests existants verts).
- Calibrer une notice inconnue prend moins de 2 min (hors tracé des grappes).

**Détecteur entraînable (§7.1), pour remplacer les règles par défaut :**
- Sur les notices Platz et Revell 07242, résultats au moins égaux aux règles sur chaque critère ci-dessus, et
  meilleurs sur les repères collés (« C8■33 ») et les chiffres détourés.
- Sur une notice d'une marque **non vue à l'entraînement** : au moins 80 % des repères trouvés sans calibrage.
- Toujours moins de 5 s par page sur la tablette, tuiles comprises ; appli plus lourde de 15 Mo au plus.
- L'export d'une notice vérifiée se ré-importe sans erreur dans l'outil d'entraînement.

## 10. Questions ouvertes

- [x] Moteur de texte : ML Kit (04/12/2026).
- [x] Mr. Color ajouté au catalogue de départ (marque « Mr. Hobby », gamme « Mr. Color », 12 codes de la notice
      Platz, migration 8 → 9). Le profil Platz traduit `28` en `C28`.
- [x] 7c découpée en 7c-1 (lecture, aperçu) et 7c-2 (poses proposées, validation) (05/12/2026).
- [x] Couleur sans pièce : pose libre sur la page, sans pièce (05/12/2026) ; règle de validation à décider à
      l'usage, au plus tard en 7c-2.
- [x] Mélanges : une pastille, composants en `manualCode`, pas de lien au stock en V1 (05/12/2026).
- [x] Grappes Revell : tracées à la main sur le plan des pièces (05/12/2026).
- [x] Grappes : étape à part du parcours, avant la détection des étapes et des poses, pour toutes les marques
      (06/12/2026).
- [x] Décalcomanies : ignorées en V1 (05/12/2026).
- [x] Revell au catalogue : absent ; ajout reporté à une reconstruction du catalogue après la brique 7
      (05/12/2026).
- [x] Ordre : brique 7 terminée avant la brique 8 (05/12/2026).
- [ ] Pose libre sans pièce : `Placements.partId` nullable ou non (début de 7c-2).
- [ ] Valeurs de `partNumbering` au-delà de `lettered` et `sequential` (7d, après essai sur une notice).
- [x] Repérage par un détecteur entraînable (YOLO, non génératif) après la brique 7, règles gardées en repli ;
      export des données d'entraînement en 7e (06/12/2026).
- [ ] Liste définitive des classes du détecteur ; type de pièce Revell en classes séparées ou en attribut.
- [ ] Plugin Flutter (`ultralytics_yolo` ou `flutter_vision`) et taille des tuiles, à l'essai sur la tablette.
- [ ] Nombre de pages vérifiées nécessaire au premier entraînement (estimé à 10 à 20 notices).
- [ ] Modèle génératif pour le seul tableau des couleurs : non retenu, à rediscuter si la lecture à règles
      échoue trop souvent.

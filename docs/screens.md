# ScaleShade — écrans de référence (V1)

Maquettes validées avec Eric le 29/11/2026. Source visuelle : https://claude.ai/artifact/RBaZzHFuAkn8PK4M6uu3Dt ;
retouches d'ergonomie après la V1 : https://claude.ai/artifact/NZnAztg41jnfQzCivNxM1S (fichiers `*_lot*`).
Les fichiers `screens/*.dc.html` sont le balisage de ces maquettes (format canvas, ne s'ouvrent pas seuls dans
un navigateur) : s'en servir pour la disposition, les textes et les couleurs, pas comme du code à reprendre.
Quand un fichier `_lot` existe, il remplace la maquette d'origine du même écran.

## Charte

- Tablette paysage, maquettes en 1280 × 800. Cibles tactiles ≥ 44 px.
- Polices : Space Grotesk (titres), Inter (texte).
- Couleurs : fond `#F4F2EE`, surfaces `#FFFFFF`, texte `#1E2124`, texte secondaire `#5F6368`,
  bordures `#C9C5BD` / `#E0DCD4`, accent (actions principales) `#C4561F`.
- États : en stock / peinte `#E3F1EA` (texte `#1F5A3F`) ; équivalent proche `#E6EEF8` ; approchant ou partiel
  `#FBEFD6` ; manquant / bloquant `#FBE4E1` (texte `#8A231A`) ; à vérifier `#FBEBD9` (texte `#7A3A0C`).
- Pastille = cercle numéroté de la teinte de la peinture. Pastille pré-placée à vérifier = contour pointillé orange.
- Navigation principale (lot 9, dessin : rail de `docs/screens/Etabli_lot10.dc.html`) : rail vertical sombre
  à gauche, 112 px, regroupé par famille. Logo ; petit titre gris « Maquettes » (non cliquable) : En cours,
  Réserve ; trait fin de 1 px ; « Peintures » : Stock, Catalogue, Achats, Commandé (chiffre en attente en haut à
  droite de l'icône) ; espace ; trait fin ; Apprentissage ; version et date du build. Entrée choisie : trait
  orange de 3 px sur le bord gauche, icône et libellé blancs (pas de fond arrondi) ; les autres en gris clair.
  Entrées de 60 px (toucher ≥ 44 px) ; le rail tient sans défiler en 1280 × 800 (environ 605 px) et défile
  seulement sur un écran plus bas. L'appli s'ouvre sur « En cours ».

### Style « Nuancier » (choisi par Eric le 07/12/2026)

Appliqué à toute l'appli ; **l'écran Stock est l'écran de référence**. Les maquettes ci-dessous datent d'avant :
garder leur disposition et leurs textes, mais leur apparence est remplacée par ce style.

- **Une seule action principale par écran ou par panneau** : bloc encre `#1E2124`, texte blanc, bande orange à
  gauche. Les autres actions sont du texte souligné (icône facultative) ; une suppression est soulignée en rouge.
- **Orange** : seulement la bande de l'action principale (et les repères « à vérifier » de la lecture
  automatique). Une sélection se marque en **encre** : cadre de 2 px ou onglet souligné.
- **Choix unique** (filtres, outils, schéma, format) : onglets soulignés, l'onglet choisi en gras avec un trait de
  3 px, un petit titre gris au-dessus de chaque groupe. Les petites pastilles arrondies restent pour les
  interrupteurs (« En stock », « Mes notes ») et les choix sur une ligne (« Elle est peinte » / « À peindre »).
- **État** (stock, équivalence, pièce peinte) : icône + libellé + trait de couleur dessous, jamais un fond coloré
  seul. Couleurs des traits : celles des états ci-dessus (texte foncé).
- **Cartes et lignes à choisir** : fond blanc, bordure de 1 px, sélection en cadre encre de 2 px. Carte de
  peinture : bande de la teinte à gauche, code en gras, marque · nom, état ; version serrée dans les listes.
- **Compteurs** : − valeur + (pots fermés, pots ouverts).
- **Angles** : 4 px partout, 16 px pour les dialogues. Cibles tactiles ≥ 44 px, action principale ≥ 52 px de haut.
- Reste à passer dans ce style : l'écran Pastilles et ses dialogues.

## Écrans

| # | Fichier | Écran | Contenu clé |
| --- | --- | --- | --- |
| 1 | Main | Nouvelle maquette (à l'achat) | photo de la boîte, scan code-barres, marque, référence, nom, échelle, alerte doublon |
| 2 | Notice, Notice_lot4 | Pages de la notice | depuis le lot 4 : pages seulement (Photo, Importer un PDF, Recadrer, Dupliquer, Supprimer, « Suivant : Couleurs »), notes en lecture seule ; le tableau des couleurs a son écran |
| 2b | Decoupage | Découpage des étapes | zones numérotées sur la page, zone incertaine en pointillé, outils Tracer / Fusionner / Couper / Supprimer |
| 3 | Palette | Palette et bilan | schéma A/B/C, une ligne par pastille (code notice, ma peinture, statut, Changer), bilan + liste d'achats |
| 4 | Pastilles, Pastilles_notes_lot4, PastillesEtape_lot7 | Saisie guidée d'une étape (7d) | page de l'étape (marques en cadre fin, pièces en petites étiquettes, renvois « ↩ 8 », interrupteurs « Pastilles » et « Mes notes ») ; à droite, outils Peinture (palette), Pièce (grappes, pavé numérique), Étape (étape reprise sur le pavé, lot 7) et Notes (barre posée sur la page), liste « Dans cette étape » (« Reprend l'étape 8 », case « Sous-ensemble à part », « sans pièce, à vérifier » en `#FBEBD9`, « Toute l'étape après montage »), « Étape vérifiée » ; sélecteur de couleurs (proposées en pointillé, « Quand peindre » avant / après montage, « Aucune », « Valider ») |
| 5 | Etabli_lot10 (variante A ; Reprise : historique) | Établi (lot 10, remplace la Reprise et l'écran 8) | ouvrir une maquette en cours mène ici, sur **Planning**. En-tête : retour, marque · échelle · état, nom, Fiche / Palette / Préparation (soulignés), ligne d'avancement « Étape 1 sur 27 · 0 terminée · 3 couleurs peintes sur 85 », onglets **Planning \| Par grappe \| Par couleur \| Liste** (toujours rouvert sur Planning). Planning : filtre « Couleur » (« Toutes » puis pastille, code, peintes/total ; défile au doigt) ; **bandeau de l'arbre** (≈ 180 px, glissé au doigt à l'horizontale avec élan, page fixe ; étape en cours visible à l'ouverture ; bord droit en fondu ; sous-ensembles en cases à tirets, « Sous-ensemble 6–8 → repris à l'étape 9 », trait fléché de la dernière étape du sous-ensemble à l'étape qui le reprend ; « Étape en cours » souligné quand une autre est choisie ; « Ton ordre de montage · Revenir à l'ordre de la notice ») ; dessous, panneau de l'étape choisie (gauche ; **« Ouvrir l'étape N »**, seule action principale, « Marquer terminée » souligné ; « Marquer la maquette terminée » quand tout est fait) ou de la couleur filtrée, et **« À prévoir »** (droite : couleurs manquantes sur une ligne avec « Liste d'achats », « À peindre avant l'étape N » ou « Rien à peindre avant l'étape N : vous pouvez l'assembler », « Pour prendre de l'avance », une ligne par couleur avec « Séance »). Portrait : panneaux l'un sous l'autre. **Lot 11** (`Assemblage_lot11`) : icône « deux pièces emboîtées » sur les cases des étapes sans peinture avant montage, « prêt » sous les pastilles des étapes prêtes à monter ; onglet « Assemblage seul » (avec l'icône) après « Toutes », qui estompe les autres étapes et change la ligne du bandeau (« Assemblage seul : 7 étapes sans peinture avant montage, dont 2 prêtes à monter ») ; panneau de l'étape : « Prêt à monter : rien à peindre avant de monter » (ou « Rien à peindre avant de monter »), « Couleurs après montage : 302, 94 » ; « À prévoir » : groupe « À monter sans attendre » (« Étape 6 · sous-ensemble 6–8 · rien à peindre », « Ouvrir »), puis « Voir les N étapes sans peinture ». **Lot 12** : sur les étapes atteignables bloquées par une peinture à acheter, « ✕ 99 » sous les pastilles (« ✕ 2 » au-delà d'une couleur ; camion quand tout est commandé), légende « ✕ manque · camion commandée » ; onglet « Bloquées » après « Assemblage seul » (« Bloquées : N étapes attendent un achat ») ; panneau : « Bloquée : il manque 99 (avant montage) · 302 commandée » avec « Voir la liste d'achats », « Code sans peinture : C215 · à lier au catalogue (Palette) » ; « À prévoir » : « 90 débloque les étapes 5, 7 et 10 · 302 (commandée) les étapes 7 et 10 », « et N autres », un seul « Liste d'achats », ligne « Codes sans peinture » avec « Palette » |
| 6 | ArriveeEtape | Arrivée sur une étape | dialogue : couleurs non marquées peintes, « Elle est peinte » / « À peindre » ; rappels du lot 7 (« Reprend l'étape 8 : avoir le sous-ensemble prêt », « Sous-ensemble : ne continue pas l'étape précédente ») |
| 7 | Etape | Étape en cours | page avec pastilles (peintes estompées + coche), rappels du lot 7 en tête du panneau, panneau en trois temps (à peindre avant / à assembler / à peindre après assemblage), cases par couleur de pièce, Pot ouvert / Pot terminé, Notes, Étape terminée ; retour « Retour au planning » vers l'établi, sur l'étape montrée (lot 10, plus de bouton « Pièces peintes ») |
| 8 | PiecesPeintes, Planning_lot8, PlanningAvance_lot8 | Pièces peintes et grappes (depuis le lot 10 : onglets de l'établi, écran 5 ; plus d'écran à part ni de lien « Pièces peintes et grappes » ; le planning ci-dessous est remis en page dans l'établi) | onglets Planning (par défaut) / Par grappe / Par couleur / Liste. **Planning** (lot 8) : filtre « Couleur » (pastilles, étapes sans la couleur estompées), arbre de montage défilant à l'horizontale (ligne principale en haut, sous-ensembles dessous avec « Sous-ensemble 6–8 » et « avancé », flèche vers chaque étape qui reprend ; case = numéro, ✓ si terminée, pastilles des couleurs ; en cours = cadre encre, choisie = anneau orange), légende, « Ton ordre de montage » et « Revenir à l'ordre de la notice » ; panneau de l'étape choisie (place dans l'arbre, couleurs avant / après montage avec « Séance », « même couleur à l'étape N », « Avancer le sous-ensemble 6–8 », « Marquer terminée », « Ouvrir l'étape N ») ou de la couleur filtrée (étapes, ce qui se peint ensemble, « Ouvrir la séance »). Autres vues : états peinte, bloquante, partielle, plus tard, **après l'étape N** (gris + icône), sans couleur |
| 8b | Seance_lot8 | Séance d'une couleur | groupes Prêt à peindre (toutes étapes, « Tout marquer peint »), Après montage (grisé « après l'étape N » tant que l'étape n'est pas terminée), Déjà peint ; un toucher coche ou décoche, la pièce reste à sa place, bandeau « Annuler » ; marques sans pièce par étape, sans case ; pot de la couleur ; « Terminer la séance » |
| 9 | Stock | Stock de peintures et consommables (**écran de référence du style Nuancier**) | recherche, filtres en onglets (peintures ou consommables, marque, pots), cartes (teinte, code, marque · nom, état), pots fermés et ouverts avec − / +, total (« vide » à 0), Ajouter |
| 10 | AjoutStock | Ajouter au stock | marque et gamme en onglets, recherche de la référence (ou « Autre marque », ou un consommable nommé), pots fermés et ouverts (− valeur +), Terminé / Suivant |
| 11 | Achats, Achats_lot5 | Liste d'achats (tablette) | « N à acheter », lignes par marque avec origine, Partager PDF/Markdown, panneau « Je ne trouve pas » ; plus de section « Commandé » |
| 12 | AchatsTelephone | Liste reçue sur le téléphone | PDF 390 × 844 : cases à cocher, « Si introuvable : » avec équivalents |

## Écrans ajoutés pendant le développement (sans maquette)

Construits selon la charte ci-dessus, validés avec Eric sur la tablette en même temps que leur brique, puis
passés au style « Nuancier » (07/12/2026).

| Écran | Brique | Contenu clé |
| --- | --- | --- |
| En cours, Réserve | 2, lot 9 | même écran de liste pour les deux entrées du rail. **En cours** : maquettes commencées, onglets Commencées (en préparation et en cours, par défaut), En préparation, Terminées, avec leur nombre ; « Gérer les marques ». **Réserve** : boîtes pas commencées, recherche seule, « + Maquette » (on ajoute une maquette à l'achat de la boîte) ; préparer une boîte la fait passer dans En cours. Statut de chaque maquette en étiquette (icône + trait, « En réserve » pour une boîte pas commencée) ; toucher une maquette ouvre sa notice, ou son établi si elle est en cours |
| Marques de maquettes | 2 | liste modifiable des fabricants de boîtes (« Gérer les marques ») |
| Catalogue | 1, 5 | références par marque et gamme, correspondances perso (colonne « Corresp. ») |
| Gérer le catalogue | 1 | ajout, modification, suppression de marques, gammes et références |
| Recadrer la page | 3, 7a | recadrage d'une page de notice ; « Photo de biais » redresse une photo prise de travers |
| Tableau des couleurs | 7b | ouvert depuis la section « Couleurs de la notice » de l'écran 2 : tableau sur sa page à gauche, lignes lues à droite (« à vérifier » en pointillé orange), valider, corriger, ajouter |
| Commandé | ergonomie lot 5 | `Commande_lot5` : articles commandés regroupés par commande, « Reçu » sur la ligne (pots fermés, « Mettre en stock »), « Tout réceptionner », « Annuler la commande » ; chiffre sur le rail |
| Apprentissage | ergonomie lot 2 | `Apprentissage_lot2` : pages prêtes par maquette et au total, notices complètes, « Exporter N pages (.zip) » |
| Pièces | 7c | onglet de la préparation : numérotation « Par grappe » ou « Numéro simple » ; ligne d'ajout d'une grappe (lettre suivante proposée, nombre de pièces, exemplaires) ; liste des grappes ; à droite, grille des pièces (inutilisée barrée, retirer, ajouter) |

À venir : écran Schémas (brique 9, `docs/specs_variantes.md`).

## Enchaînements

- Préparation (revue le 06/12/2026) : 1 → 2 (import) → Tableau des couleurs → Pièces → 2b → 4 → Schémas et 3
  (schéma, palette, bilan) → Lancer la maquette.
- À l'établi : 5 → 6 (si couleurs non peintes) → 7 ; 5 et 7 → 8 (Planning) → 8b (séance) ; « Ouvrir l'étape N »
  du Planning → 6 → 7 sur n'importe quelle étape ; « Étape terminée » → étape suivante non terminée dans l'ordre
  de montage personnel.
- Stock : 9 → 10 (en boucle avec Suivant) → 9.
- Lecture du tableau : 2 → Tableau des couleurs → 2 (les lignes validées deviennent des pastilles, écran 3).
- Achats : 11 → partage → 12 ; « Je ne trouve pas » remplace la ligne par l'équivalent choisi ; « Commandé » fait
  passer la ligne dans l'écran Commandé → « Reçu » → stock.

Les données affichées (codes, nombres, étapes) sont des exemples ; les références entre crochets
(`[réf.]`, `[Nom de la maquette]`) sont des emplacements à remplir par les vraies données.

# ScaleShade — écrans de référence (V1)

Maquettes validées avec Eric le 29/11/2026. Source visuelle : https://claude.ai/artifact/RBaZzHFuAkn8PK4M6uu3Dt
Les fichiers `screens/*.dc.html` sont le balisage de ces maquettes (format canvas, ne s'ouvrent pas seuls dans
un navigateur) : s'en servir pour la disposition, les textes et les couleurs, pas comme du code à reprendre.

## Charte

- Tablette paysage, maquettes en 1280 × 800. Cibles tactiles ≥ 44 px.
- Polices : Space Grotesk (titres), Inter (texte).
- Couleurs : fond `#F4F2EE`, surfaces `#FFFFFF`, texte `#1E2124`, texte secondaire `#5F6368`,
  bordures `#C9C5BD` / `#E0DCD4`, accent (actions principales) `#C4561F`.
- États : en stock / peinte `#E3F1EA` (texte `#1F5A3F`) ; équivalent proche `#E6EEF8` ; approchant ou partiel
  `#FBEFD6` ; manquant / bloquant `#FBE4E1` (texte `#8A231A`) ; à vérifier `#FBEBD9` (texte `#7A3A0C`).
- Pastille = cercle numéroté de la teinte de la peinture. Pastille pré-placée à vérifier = contour pointillé orange.
- Navigation principale : rail vertical sombre à gauche (Maquettes, Stock, Achats, Catalogue).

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
- Hors de ce passage, refaits plus tard directement dans ce style : la liste d'achats (brique 8.3) et l'écran
  Pastilles avec ses dialogues (après la validation de la 7d-2).

## Écrans

| # | Fichier | Écran | Contenu clé |
| --- | --- | --- | --- |
| 1 | Main | Nouvelle maquette (à l'achat) | photo de la boîte, scan code-barres, marque, référence, nom, échelle, alerte doublon |
| 2 | Notice | Import et lecture de la notice | pages à gauche, page au centre avec tableau des couleurs repéré, couleurs lues à droite (ligne « à vérifier ») |
| 2b | Decoupage | Découpage des étapes | zones numérotées sur la page, zone incertaine en pointillé, outils Tracer / Fusionner / Couper / Supprimer |
| 3 | Palette | Palette et bilan | schéma A/B/C, une ligne par pastille (code notice, ma peinture, statut, Changer), bilan + liste d'achats |
| 4 | Pastilles | Saisie guidée d'une étape (7d) | page de l'étape (marques en cadre fin, pièces en petites étiquettes demi-transparentes, bouton « Pastilles » pour les masquer) ; à droite, outils Pastille (palette) et Pièce (grappes, pavé numérique), liste de l'étape (« sans pièce, à vérifier » en `#FBEBD9`), « Étape vérifiée » ; sélecteur de couleurs (proposées en pointillé, « Aucune », « Valider ») |
| 5 | Reprise | Reprise de la maquette | assemblage (étape N/total) et peinture (couleurs posées) côte à côte, « À faire maintenant » |
| 6 | ArriveeEtape | Arrivée sur une étape | dialogue : couleurs non marquées peintes, « Elle est peinte » / « À peindre » |
| 7 | Etape | Étape en cours | page avec pastilles (peintes estompées + coche), cases par couleur de pièce, Pot ouvert / Pot terminé, Étape terminée |
| 8 | PiecesPeintes | Pièces peintes et grappes | vue par grappe (états colorés), bascule Par couleur / Liste, filtre par pastille |
| 9 | Stock | Stock de peintures et consommables (**écran de référence du style Nuancier**) | recherche, filtres en onglets (peintures ou consommables, marque, pots), cartes (teinte, code, marque · nom, état), pots fermés et ouverts avec − / +, total (« vide » à 0), Ajouter |
| 10 | AjoutStock | Ajouter au stock | marque et gamme en onglets, recherche de la référence (ou « Autre marque », ou un consommable nommé), pots fermés et ouverts (− valeur +), Terminé / Suivant |
| 11 | Achats | Liste d'achats (tablette) | lignes par marque avec origine, Partager PDF/Markdown, panneau « Je ne trouve pas » |
| 12 | AchatsTelephone | Liste reçue sur le téléphone | PDF 390 × 844 : cases à cocher, « Si introuvable : » avec équivalents |

## Écrans ajoutés pendant le développement (sans maquette)

Construits selon la charte ci-dessus, validés avec Eric sur la tablette en même temps que leur brique, puis
passés au style « Nuancier » (07/12/2026).

| Écran | Brique | Contenu clé |
| --- | --- | --- |
| Maquettes | 2 | liste des maquettes avec filtres par statut en onglets (Toutes, En cours, En préparation, Stock de boîtes, Terminées, avec leur nombre), statut de chaque maquette en étiquette (icône + trait), « + Maquette » ; toucher une maquette ouvre sa notice, ou sa Reprise si elle est en cours |
| Marques de maquettes | 2 | liste modifiable des fabricants de boîtes (« Gérer les marques ») |
| Catalogue | 1, 5 | références par marque et gamme, correspondances perso (colonne « Corresp. ») |
| Gérer le catalogue | 1 | ajout, modification, suppression de marques, gammes et références |
| Recadrer la page | 3, 7a | recadrage d'une page de notice ; « Photo de biais » redresse une photo prise de travers |
| Tableau des couleurs | 7b | ouvert depuis la section « Couleurs de la notice » de l'écran 2 : tableau sur sa page à gauche, lignes lues à droite (« à vérifier » en pointillé orange), valider, corriger, ajouter |
| Pièces | 7c | onglet de la préparation : numérotation « Par grappe » ou « Numéro simple » ; ligne d'ajout d'une grappe (lettre suivante proposée, nombre de pièces, exemplaires) ; liste des grappes ; à droite, grille des pièces (inutilisée barrée, retirer, ajouter) |

À venir : écran Schémas (brique 9, variantes ; voir `docs/specs_variantes.md`).
L'étape Grappes à zones sur le plan des pièces et le dialogue de calibrage sont abandonnés (06/12/2026).

## Enchaînements

- Préparation (revue le 06/12/2026) : 1 → 2 (import) → Tableau des couleurs → Pièces → 2b → 4 → Schémas et 3
  (schéma, palette, bilan) → Lancer la maquette. Ancien ordre : 1 → 2 → 2b → 3 → 4.
- À l'établi : 5 → 6 (si couleurs non peintes) → 7 ; 5 et 7 → 8.
- Stock : 9 → 10 (en boucle avec Suivant) → 9.
- Lecture du tableau : 2 → Tableau des couleurs → 2 (les lignes validées deviennent des pastilles, écran 3).
- Achats : 11 → partage → 12 ; « Je ne trouve pas » remplace la ligne par l'équivalent choisi.

Les données affichées (codes, nombres, étapes) sont des exemples ; les références entre crochets
(`[réf.]`, `[Nom de la maquette]`) sont des emplacements à remplir par les vraies données.

# ScaleShade — écrans de référence (V1)

Source visuelle : https://claude.ai/artifact/RBaZzHFuAkn8PK4M6uu3Dt ;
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
  Réserve ; trait fin de 1 px ; « Atelier » : Stock, Nuancier, Achats, Commandé (chiffre en attente en haut à
  droite de l'icône) ; espace ; trait fin ; Apprentissage, Sauvegarde (lot 18a) ; version et date du build. Entrée choisie : trait
  orange de 3 px sur le bord gauche, icône et libellé blancs (pas de fond arrondi) ; les autres en gris clair.
  Entrées de 60 px (toucher ≥ 44 px) ; le rail tient sans défiler en 1280 × 800 (environ 650 px, et jusqu'à un texte agrandi à 1,3) et défile
  seulement sur un écran plus bas. L'appli s'ouvre sur « En cours ».

### Style « Nuancier »

Appliqué à toute l'appli ; **l'écran Stock est l'écran de référence**. Les maquettes ci-dessous datent d'avant :
garder leur disposition et leurs textes, mais leur apparence est remplacée par ce style.

- **Une seule action principale par écran ou par panneau** : bloc encre `#1E2124`, texte blanc, bande orange à
  gauche. Les autres actions sont du texte souligné (icône facultative) ; une suppression est soulignée en rouge.
- **Orange** : seulement la bande de l'action principale (et les repères « à vérifier » de la lecture
  automatique). Une sélection se marque en **encre** : cadre de 2 px ou onglet souligné. Exceptions : le
  rail et la liste des séances du planning (lot 17b), trait orange de 3 px à gauche.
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
| 4 | Pastilles, Pastilles_notes_lot4, PastillesEtape_lot7 | Saisie guidée d'une étape (7d) | page de l'étape (marques en cadre fin, pièces en petites étiquettes, renvois « ↩ 8 », interrupteurs « Pastilles » et « Mes notes ») ; à droite, outils Peinture (palette), Pièce (grappes, pavé numérique), Étape (étape reprise sur le pavé, lot 7), Décal (brique 10) et Notes (barre posée sur la page), liste « Dans cette étape » (« Reprend l'étape 8 », case « Sous-ensemble à part », « sans pièce, à vérifier » en `#FBEBD9`, « Toute l'étape après montage »), « Étape vérifiée » ; sélecteur de couleurs (proposées en pointillé, « Quand peindre » avant / après montage, « Aucune », « Valider ») |
| 5 | Etabli_lot10, Assemblage_lot11 | Établi | ouvrir une maquette en cours mène ici, toujours sur **Planning**, en plein écran, dans la vue « Séances » (écran 5b) ; la suite décrit la vue **« Arbre par étape »**. En-tête : retour, marque · échelle · état, nom, Fiche / Palette / Préparation (soulignés), « Étape 1 sur 27 · 0 terminée · 3 couleurs peintes sur 85 », onglets **Planning \| Par grappe \| Par couleur \| Liste**. Filtre en onglets soulignés, choix unique : Toutes, Assemblage seul (icône pièce de puzzle), Bloquées (✕), puis une pastille par couleur (code, peintes/total) ; les étapes hors filtre sont estompées et la ligne du bandeau le résume. **Bandeau de l'arbre** (≈ 180 px, glissé au doigt, page fixe, étape en cours visible à l'ouverture, fondu à droite) : ligne principale, sous-ensembles en cases à tirets (« Sous-ensemble 6–8 → repris à l'étape 9 » ou « 6–8 → 9 »), flèche vers l'étape qui reprend ; case = numéro (✓ si terminée), pastilles des couleurs, icône puzzle si sans peinture, « prêt » si prête à monter, « ✕ 99 » (camion si commandée) si bloquée ; en cours = cadre encre, choisie = anneau orange ; légende ; « Étape en cours » ; « Ton ordre de montage · Revenir à l'ordre de la notice ». Dessous à gauche, panneau de l'étape choisie : place dans l'arbre, « Prêt à monter : rien à peindre avant de monter » ou « Bloquée : il manque 99 (avant montage) » avec « Voir la liste d'achats », couleurs avant / après montage avec « Séance », « même couleur à l'étape N », « Avancer le sous-ensemble 6–8 », « Marquer terminée », **« Ouvrir l'étape N »** (seule action principale ; « Marquer la maquette terminée » quand tout est fait) ; ou panneau de la couleur filtrée (étapes, « Ouvrir la séance »). À droite, **« À prévoir »** : « 90 débloque les étapes 5, 7 et 10 · 302 (commandée) l'étape 7 », « et N autres », « Liste d'achats » ; codes sans peinture avec « Palette » ; « À peindre avant l'étape N » ou « Rien à peindre… vous pouvez l'assembler » ; « Pour prendre de l'avance » (une ligne par couleur avec « Séance ») ; « À monter sans attendre » (« Étape 6 · sous-ensemble 6–8 · rien à peindre », « Ouvrir »), « Voir les N étapes sans peinture ». Portrait : panneaux l'un sous l'autre |
| 5b | Seances_lot17 (vue A) | Planning par séances (lot 17) | au bout de la ligne des onglets, « Vue » : **Séances \| Arbre par séance \| Arbre par étape** (choix gardé tant que l'établi est ouvert). **Séances**, à gauche : « Montage de départ » (« Montage 1 » si une étape était déjà terminée), « Peinture 1 », « Montage 2 »…, puis « Décalques » ; résumé, état (« en cours », « 1 à acheter »), trait orange sur la séance choisie. À droite, un montage : étapes groupées par la couleur qu'elles permettent de peindre, case, « Ouvrir », « Prêt » dans une séance future, puis les suggestions « Monter l'étape 11 d'abord » / « Garder la peinture avant » sur fond gris avec leur gain ; une peinture : « Pour débloquer la suite » et « À prendre en avance », stock, « Séance » ou « Achats ». Une seule action principale (« Ouvrir l'étape N », « Commencer par… », « Passer à Peinture 1 », « Marquer la maquette terminée ») ; une séance future dit ce qu'elle attend. **Arbre par séance** : une colonne par séance, une case par étape ou couleur ; toucher une case montre ses liens et son action en bas, toucher un titre ouvre la séance. Détail : `docs/specs_seances.md` |
| 6 | ArriveeEtape | Arrivée sur une étape | dialogue : couleurs non marquées peintes, « Elle est peinte » / « À peindre » ; rappels du lot 7 (« Reprend l'étape 8 : avoir le sous-ensemble prêt », « Sous-ensemble : ne continue pas l'étape précédente ») |
| 7 | Etape | Étape en cours | page avec pastilles (peintes estompées + coche), rappels du lot 7 en tête du panneau, panneau en trois temps (à peindre avant / à assembler / à peindre après assemblage), cases par couleur de pièce, Pot ouvert / Pot terminé, Notes, Étape terminée ; retour « Retour au planning » vers l'établi, sur l'étape montrée (lot 10, plus de bouton « Pièces peintes ») |
| 8 | PiecesPeintes, Planning_lot8, PlanningAvance_lot8 | Pièces peintes (onglets Par grappe, Par couleur, Liste de l'établi) | états peinte, bloquante, partielle, plus tard, **après l'étape N** (gris + icône), sans couleur. Les maquettes de planning du lot 8 donnent le détail du panneau de l'étape et de la couleur, remis en page dans l'établi (écran 5) |
| 8b | Seance_lot8 | Séance d'une couleur | groupes Prêt à peindre (toutes étapes, « Tout marquer peint »), Après montage (grisé « après l'étape N » tant que l'étape n'est pas terminée), Déjà peint ; un toucher coche ou décoche, la pièce reste à sa place, bandeau « Annuler » ; marques sans pièce par étape, avec une case (lot 17b) ; pot de la couleur ; « Terminer la séance » |
| 9 | Stock | Stock de peintures et consommables (**écran de référence du style Nuancier**) | recherche, filtres en onglets (peintures ou consommables, marque, pots), cartes (teinte, code, marque · nom, état), pots fermés et ouverts avec − / +, total (« vide » à 0), Ajouter |
| 10 | AjoutStock | Ajouter au stock | marque et gamme en onglets, recherche de la référence (ou « Autre marque », ou un consommable nommé), pots fermés et ouverts (− valeur +), Terminé / Suivant |
| 11 | Achats, Achats_lot5 | Liste d'achats (tablette) | « N à acheter », lignes par marque avec origine, Partager PDF/Markdown, panneau « Je ne trouve pas » ; plus de section « Commandé » |
| 12 | AchatsTelephone | Liste reçue sur le téléphone | PDF 390 × 844 : cases à cocher, « Si introuvable : » avec équivalents |

## Écrans ajoutés pendant le développement (sans maquette)

Construits selon la charte ci-dessus, validés avec Eric sur la tablette, au style « Nuancier ».

| Écran | Brique | Contenu clé |
| --- | --- | --- |
| En cours, Réserve | 2, lot 9 | même écran de liste pour les deux entrées du rail. **En cours** : maquettes commencées, onglets Commencées (en préparation et en cours, par défaut), En préparation, Terminées, avec leur nombre ; « Gérer les marques ». **Réserve** : boîtes pas commencées, recherche seule, « + Maquette » (on ajoute une maquette à l'achat de la boîte) ; préparer une boîte la fait passer dans En cours. Statut de chaque maquette en étiquette (icône + trait, « En réserve » pour une boîte pas commencée) ; toucher une maquette ouvre sa notice, ou son établi si elle est en cours |
| Marques de maquettes | 2 | liste modifiable des fabricants de boîtes (« Gérer les marques ») |
| Nuancier (ex-Catalogue, lot 13) | 1, 5 | références de peinture par marque et gamme, correspondances perso (colonne « Corresp. ») |
| Gérer le catalogue | 1 | ajout, modification, suppression de marques, gammes et références |
| Recadrer la page | 3, 7a | recadrage d'une page de notice ; « Photo de biais » redresse une photo prise de travers |
| Tableau des couleurs | 7b | ouvert depuis la section « Couleurs de la notice » de l'écran 2 : tableau sur sa page à gauche, lignes lues à droite (« à vérifier » en pointillé orange), valider, corriger, ajouter |
| Commandé | ergonomie lot 5 | `Commande_lot5` : articles commandés regroupés par commande, « Reçu » sur la ligne (pots fermés, « Mettre en stock »), « Tout réceptionner », « Annuler la commande » ; chiffre sur le rail |
| Apprentissage | ergonomie lot 2 | `Apprentissage_lot2` : pages prêtes par maquette et au total, notices complètes, « Exporter N pages (.zip) » |
| Pièces | 7c | onglet de la préparation : numérotation « Par grappe » ou « Numéro simple » ; ligne d'ajout d'une grappe (lettre suivante proposée, nombre de pièces, exemplaires) ; liste des grappes ; à droite, grille des pièces (inutilisée barrée, retirer, ajouter) |

## Écrans des décalcomanies (brique 10 : tous faits, 10a à 10d ; validés le 30/12/2026, build 25)

Maquettes : https://claude.ai/artifact/2z2bEh2Z5CW3S8cfsE7Eny ; balisage dans `screens/*_decal.dc.html`.
Spec : `docs/specs_decalques.md`. Repère décalque = losange encre avec le numéro (les pastilles restent rondes).

| Fichier | Écran | Contenu clé |
| --- | --- | --- |
| Pastilles_decal | Écran 4, outil Décal | outils Peinture \| Pièce \| Étape \| Décal \| Notes ; planche (Boîte, planche du commerce) et schéma (Tous, A, B) en onglets ; numéro + pavé (lettre pour `14a`) ; bandeau « Touchez le repère imprimé… » ; décalques listés à part dans « Dans cette étape » |
| PageMarquage_decal | Écran 4 sur la page de marquage | « Marquage final (B) » ; décalques reliés grisés « posé ét. 5 » ; dialogue « Relier à l'étape 5 » / « Nouvelle pose » ; compte reliés / propres à la page ; « Page vérifiée » |
| Decoupage_decal | Écran 2b | « Cette page » : Étapes \| Page de marquage \| Autre ; schéma de la page ; liste des pages de marquage. **Fait (10a)**, écart validé le 13/12 : « Cette page » et le schéma sur une ligne au-dessus de la page (pas dans le panneau), outils de tracé masqués sur une page de marquage, marquages en fin de liste des étapes sous « Après le montage » |
| Etape_decal | Écran 7 | 3e temps « Décalques » : vernis brillant passé, une case par décalque (toucher = posé, appui long = abîmé), « abîmé → Cartograf 7 », vernis mat |
| Abime_decal | Dialogue « abîmé » | Remplacer par \| Peindre à la place \| Ignorer ; couleurs de la palette cochées + « Nouvelle couleur » ; pots (en stock, manquant → achats, équivalent) ; « Tracer le dessin (Notes) » |
| Planning_decal | Écran 5 | filtre « Décalques », case « MF (B) » après le montage, repère décalque dans les cases, interrupteur « Regrouper les décalques » ; panneau du marquage final (séance en 3 temps, « manque assouplissant ») ; « À prévoir ». **Fait (10c-2, 10d-1)** : « Séances décalques » et « Il manque … » dans « À prévoir », écran de séance en trois moments ; aucune étape bloquée par un vernis ou un assouplissant (à valider) |
| Sauvegarde | lot 18a, pas de maquette : `docs/specs_sauvegarde.md` §8 | à gauche « Sauvegarder » : dernière sauvegarde, contenu et taille ; progression avec « Annuler » ; fichier prêt : « Enregistrer sur la tablette » (principal), « Partager », « Refaire ». À droite « Restaurer » (18b) : « Choisir une sauvegarde… », comparaison tablette / sauvegarde, puis « Restauré le… » avec « Tout est bon, libérer la place » et « Revenir aux données d'avant » |
| Planches_decal | Stock, catégorie Décalques (pas d'entrée à part dans le rail) | filtre Catégorie : Peintures \| Consommables \| Décalques ; liste Toutes \| En stock \| Affectées, état neuve / entamée / épuisée / à acheter ; fiche : état, maquette, notice de marquage, « Affecter à une maquette ». **Fait (10d-2)** : « Tout » gardé dans Catégorie ; interrupteur « À acheter » et « Remettre en stock » sur la fiche |
| FicheAchats_decal | Fiche maquette, achats, consommable | section Décalques de la fiche (planches, besoins génériques) ; ligne « Assouplissant (au choix) » et XF-2 du décalque 21 dans les achats ; champ Type d'un consommable. **Fait (10d-1, 10d-2)** : type et pots dans un dialogue « Ajouter un consommable » (pas dans l'écran d'ajout) ; section « Besoins des décalques » aussi dans l'onglet Besoins |

## Écrans des variantes (brique 9 : tous faits ; validés le 30/12/2026, build 30)

Sans maquette, construits d'après `docs/specs_variantes.md` et la charte.

| Écran | Contenu clé |
| --- | --- |
| Schémas | depuis la fiche maquette, « Schémas et variantes » ; onglets **Schémas \| Comparaison** ; original et variantes (4 au plus), changements, « N à répartir · N à vérifier », peintures à acheter ; Renommer, Dupliquer, Supprimer, « Choisir pour la réalisation » ; « Nouvelle variante » |
| Comparaison (onglet) | une ligne par couleur de l'original, une colonne par variante : « inchangée », nouvelle couleur ou « N à répartir », croix rouge si aucun pot ; couleurs `V1`… puis « Planche(s) » en fin de tableau ; toucher une case ouvre la Correspondance sur cette couleur ; « Exporter en Markdown » |
| Correspondance | une ligne par couleur : ce qu'elle devient, pièces, pot ; à droite, vignette de la notice et actions (remplacer, « + Ajouter une couleur », changer de pot, revenir à l'original) ; « Répartir (N) » et « Retoucher étape par étape » |
| Pastilles en mode variante | outils **Peinture \| Décal \| Notes** ; pièce à répartir en grosses cases, « Plusieurs couleurs », « Autres couleurs… », « Pièce suivante à répartir » ; « Garder » ou « Rétablir » une pièce à vérifier ; interrupteurs « Pastilles », « Notes original », « Notes variante » |
| Étape à l'établi | mention « à répartir » ; notes « Original \| Variante » quand une variante est active |

## Enchaînements

- Préparation : 1 → 2 (import) → Tableau des couleurs → Pièces → 2b → 4 → Schémas et 3
  (schéma, palette, bilan) → Lancer la maquette.
- À l'établi : 5b (Séances, vue par défaut) ou 5 (Arbre par étape) → « Ouvrir l'étape N », sur n'importe quelle étape → 6 (si couleurs non peintes) → 7
  → « Retour au planning » ; 5 ou 5b → 8b (séance d'une couleur) ; « Étape terminée » → étape suivante non terminée dans
  l'ordre de montage personnel.
- Stock : 9 → 10 (en boucle avec Suivant) → 9.
- Lecture du tableau : 2 → Tableau des couleurs → 2 (les lignes validées deviennent des pastilles, écran 3).
- Achats : 11 → partage → 12 ; « Je ne trouve pas » remplace la ligne par l'équivalent choisi ; « Commandé » fait
  passer la ligne dans l'écran Commandé → « Reçu » → stock.

Les données affichées (codes, nombres, étapes) sont des exemples ; les références entre crochets
(`[réf.]`, `[Nom de la maquette]`) sont des emplacements à remplir par les vraies données.

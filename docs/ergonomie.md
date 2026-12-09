# ScaleShade — retouches d'ergonomie (après la V1)

Liste tenue avec Eric, regroupée par écran. Un lot = une session Claude Code : lire le lot, proposer le plan,
puis coder. Cocher le lot une fois validé sur la tablette.

## Lot 1 — Correctif : le bandeau noir en bas de l'écran ne disparaît plus

Signalé par Eric le 09/12/2026. Constat : après une action (ex. « Mr. Hobby C63 passe dans « Commandé » » avec
« Annuler »), le bandeau reste affiché indéfiniment, et même en changeant d'écran par le rail (vu sur Maquettes).

- [x] Tous les bandeaux de l'appli disparaissent seuls au bout de **6 secondes** (choix d'Eric : 5 à 6 s), y
      compris ceux qui ont un bouton « Annuler ».
- [x] Piste à vérifier au plan : dans les versions récentes de Flutter, un `SnackBar` avec une action peut rester
      affiché par défaut ; forcer la disparition (`persist: false` si le paramètre existe dans la version du
      projet) et `duration: 6 s`.
- [x] Un seul utilitaire partagé dans `lib/core/widgets/` pour afficher ces bandeaux, utilisé partout (rechercher
      tous les `showSnackBar`) ; le bandeau précédent est retiré avant d'en afficher un nouveau.
- [x] Proposition : retirer aussi le bandeau quand on change d'entrée du rail.

## Lot 2 — Apprentissage : sortir l'export de l'écran Repères, supprimer l'écran Repères

Décidé avec Eric le 08/12/2026. Constat : depuis la 7e, l'export tire déjà les boîtes de la saisie (marques de
couleur, repères des pièces posées, numéros et cadres d'étape, lignes du tableau) ; l'écran Repères fait double
emploi avec la pose guidée.

- [x] Retirer le bouton « Repères pour l'apprentissage » du panneau Annotations (onglet Notice).
- [x] Nouvelle entrée du rail de navigation, au même niveau que Stock et Maquettes, **placée tout en haut** du
      rail : écran Apprentissage avec le nombre de pages prêtes (par maquette et au total) et le bouton
      « Exporter » (même `.zip` Ultralytics qu'aujourd'hui, `markers/training_export.dart`, toutes les maquettes).
      Maquette (09/12/2026) : https://claude.ai/artifact/NZnAztg41jnfQzCivNxM1S, copie
      `docs/screens/Apprentissage_lot2.dc.html` : compteurs (pages prêtes, notices complètes, repère « 10 à 20
      notices conseillées »), tableau par maquette (pages prêtes / total, reste à faire, lien vers les Pastilles),
      bouton « Exporter N pages (.zip) ».
- [x] **Version et date du build en bas du rail** (demandé par Eric le 09/12/2026, pour situer ses retours de
      test) : petit texte gris, par ex. « v1.0.0 · 12 » puis « 09/12 07:50 ». Proposition sans nouvelle dépendance :
      version et numéro de build lus dans une constante `lib/core/app_info.dart`, que Claude Code augmente de 1 à
      chaque lot livré sur la tablette (et reporte dans `pubspec.yaml`) ; date du build passée par
      `--dart-define=BUILD_DATE=…` dans la commande de lancement (affiche « dev » si absente). Alternative :
      paquet `package_info_plus` (nouvelle dépendance, accord d'Eric nécessaire). À trancher au plan.
- [x] Page qui ne contient que le tableau des couleurs : prête automatiquement quand le tableau n'a plus de
      ligne à vérifier (elle ne se vérifiait qu'à la main dans l'écran Repères).
- [x] **Supprimer l'écran Repères** (`markers_screen.dart`) et ce qui ne sert qu'à lui : propositions de repères
      (`proposedMarkers`, `MarkerRepository.propose`, `move`, `setKind`, `setVerified`), vérification manuelle des
      pages. À examiner au plan : sort des tables `PageMarkers` et de `ManualPages.verifiedAt` (migration), et des
      anciennes clés `codeMarks` / `partLabels` de `PageReadings` qui ne servaient plus qu'à ces propositions.
      `ZoneEditor` reste (utilisé par le découpage des étapes).
- [x] Mettre à jour `lib/features/markers/CLAUDE.md`, `docs/decisions.md` et `docs/specs_lecture_auto.md`.

## Lot 3 — Pastilles posées : taille fixe à l'écran quand on zoome

Demandé par Eric le 08/12/2026. Constat : en zoom, les pastilles grossissent avec la page et cachent ce qu'il faut
lire ; elles doivent garder la même taille à l'écran pour qu'en zoom large on voie ce qu'il y a autour.
Prolonge le retour du 06/12/2026 (« les pastilles posées masquent la page scannée »).

- [x] Dans `placements/step_page_view.dart` : la position d'une pastille reste attachée à la page (fraction 0 à
      1), mais sa taille, le décalage et le trait vers la pièce, le nom de la pièce et le numéro sont dessinés en
      pixels d'écran (contre-échelle 1/zoom). Même règle pour l'ancre et la zone de toucher.
- [x] Les cadres des marques de couleur et des repères de pièces restent à l'échelle de la page (ils encadrent
      un élément imprimé).
- [x] Même comportement partout où la vue d'étape est affichée : écran Pastilles et établi (étape en cours,
      reprise).
- [x] Vérifier sur la tablette au zoom minimal, moyen et maximal, avec le stylet.

Livré le 09/12/2026 (build 3) : `ZoomableView` / `ZoomScope` dans `lib/core/widgets/zoom_scope.dart`, réutilisé
par le lot 4. Testé par Eric le 09/12/2026 : les pastilles pièce + couleur semblent « se réduire un peu » en zoom ;
mesure faite, leur taille à l'écran est constante (l'effet vient de la page et des cadres des marques qui
grossissent autour). Choix d'Eric : **garder tel quel** (pas de croissance partielle avec le zoom, pas de taille
compacte agrandie).

## Lot 4 — Annoter pendant la pose des pastilles ; onglet Notice réduit à l'import

Demandé par Eric le 08/12/2026. Constat : il veut prendre ses notes au moment où il pose les pastilles, sur
l'étape qu'il a sous les yeux ; l'annotation dans l'onglet Notice devient inutile.

- [x] Écran Pastilles : outils **« Peinture | Pièce | Notes »** (l'outil « Pastille » est renommé « Peinture »,
      choix d'Eric le 09/12/2026). Avec « Notes », le stylet dessine ; le doigt zoome toujours. Avec Peinture ou
      Pièce, le stylet pose comme avant.
- [x] **Option B retenue** (09/12/2026) : les outils de notes (Stylo, Surligneur, Gomme, couleurs, Annuler) sont
      dans une petite barre verticale posée sur la page, en haut à gauche, visible seulement avec l'outil Notes ;
      le panneau de droite garde la liste des couleurs de la notice. Maquettes :
      https://claude.ai/artifact/NZnAztg41jnfQzCivNxM1S, copies `docs/screens/Pastilles_notes_lot4.dc.html` et
      `docs/screens/Notice_lot4.dc.html`.
- [x] Même calque d'annotations qu'aujourd'hui (`manual/annotations.dart`, un calque par page de notice) : un
      trait tracé sur la vue d'étape est enregistré en coordonnées de la page entière. Les notes déjà faites dans
      l'onglet Notice restent et apparaissent dans les étapes. Pas de migration attendue.
- [x] En-tête d'étape : deux interrupteurs d'affichage, « Pastilles » et « Mes notes » (reprend « Afficher les
      annotations »).
- [x] Onglet Notice : retirer le panneau Annotations (et « Dessiner au doigt » s'il n'a plus d'usage). Il garde
      la liste des pages, Photo, Importer un PDF, Recadrer, Dupliquer, Supprimer, et « Suivant : Couleurs ».
      La page agrandie en profite pour prendre la place du panneau.
- [x] Établi (étape en cours, reprise) : notes visibles **et modifiables**, avec le même outil « Notes »
      (décidé par Eric le 08/12/2026).
- [x] Épaisseur des traits **constante à l'écran**, comme les pastilles du lot 3 : le tracé reste attaché à la
      page, mais son épaisseur est dessinée en pixels d'écran (contre-échelle 1/zoom), quel que soit le zoom au
      moment du tracé ou de l'affichage (décidé par Eric le 08/12/2026). À faire après le lot 3 (même vue d'étape).

Livré le 09/12/2026 (build 4) : `lib/features/manual/notes.dart` (couche, barre, annulation). Les notes restent
affichées en lecture seule dans l'onglet Notice (accord d'Eric). À l'établi : bouton « Notes » dans l'en-tête, plus
les deux interrupteurs. Anciens traits : épaisseur stockée ignorée, dessinés eux aussi à épaisseur fixe à l'écran.

## Lot 5 — Séparer la liste d'achats et l'attente de réception

Demandé par Eric le 09/12/2026. Constat : la section « Commandé » et ses boutons « Reçu » en bas de la liste
d'achats mélangent deux moments différents ; les entrées en stock d'achats doivent se faire depuis un écran à part.

- [x] Nouvelle entrée du rail **« Commandé »** (choix d'Eric, 09/12/2026 : dire clairement que c'est déjà
      commandé), juste **sous « Achats »** : les articles
      commandés (`PurchaseMarks.orderedAt`), avec la date de commande, les maquettes qui les attendent,
      « Reçu » (nombre de pots fermés → stock, l'équivalent devient la peinture choisie des pastilles comme
      aujourd'hui) et « Annuler la commande » (retour dans la liste d'achats). **Chiffre sur l'icône du rail**
      (nombre d'articles commandés en attente, masqué à 0), validé par Eric le 09/12/2026.
- [x] Liste d'achats : retirer la section « Commandé » ; en-tête « N à acheter » seulement. « Commandé » sur une
      ligne la fait passer dans l'écran Commandé (message « … passe dans « Commandé » » avec « Annuler », comme aujourd'hui).
      La section « Codes sans peinture du catalogue » reste dans les achats.
- [x] Maquettes des deux écrans : https://claude.ai/artifact/NZnAztg41jnfQzCivNxM1S (validées par Eric le
      09/12/2026 ; copies dans `docs/screens/Achats_lot5.dc.html` et `docs/screens/Commande_lot5.dc.html`). Propositions qu'elles contiennent : articles regroupés par date de commande ; « Reçu » ouvre la réception sur la ligne même (compteur « − 1 + » des pots fermés, « Mettre en
      stock », « Annuler »), sans dialogue ; un équivalent commandé porte l'étiquette « équivalent » et
      « à la place de … » ; chiffre du rail dans un petit carré clair, angles 4 px.
- [x] Articles regroupés par commande (date de commande), avec **« Tout réceptionner »** sur chaque commande
      (voulu par Eric, 09/12/2026) : ouvre la réception sur toutes les lignes de la commande à la fois (1 pot fermé
      par défaut, ajustable par ligne), puis un seul « Mettre en stock » ; une ligne peut être retirée de la
      réception si elle n'est pas arrivée.
- [x] Export (PDF / Markdown) : **seulement les articles à acheter**, jamais les commandés (décidé par Eric,
      09/12/2026).
      Attention : l'export générique de la 8.4 (`shoppingDocument`) ajoute aujourd'hui « Déjà commandé » en fin
      de document : à retirer.
- [x] Mêmes données qu'aujourd'hui, pas de migration attendue : un nouvel écran dans `lib/features/shopping/`,
      à partir de `purchase_list.dart` et `purchase_repository.dart`, en style « Nuancier ». Mettre à jour
      `lib/features/shopping/CLAUDE.md`.

## Lot 6 — Peinture avant ou après montage

Signalé par Eric le 09/12/2026. Constat : l'établi suppose que tout se peint avant d'assembler l'étape ; or il
vaut parfois mieux assembler des pièces à nu et les peindre ensemble. Le moment de peinture se décide **à la
pose des pièces** (écran Pastilles, 7d), étape sous les yeux, pas à la déclaration des grappes. Les notices
indiquent rarement quand peindre : l'appli ne demande rien, Eric reporte plus loin seulement quand il le sait.

- [x] Sélecteur de couleurs de la pièce (`docs/specs_lecture_auto.md` §5.3) : pour chaque couleur cochée, un choix
      **« Avant | Après montage »**, « Avant » par défaut (la pose reste à 3 touchers). Choix par couleur et non
      par pièce : une pièce peut avoir sa base peinte sur grappe et un détail après assemblage.
- [x] « Après montage » : **par défaut, peinture à la fin de l'étape en cours** (décidé par Eric le 09/12/2026).
      Possibilité de reporter le point peinture à une étape plus loin (ex. « après l'étape 6 », fuselage fermé),
      sans question posée à chaque fois.
- [x] En-tête d'étape (écran Pastilles) : raccourci « Toute l'étape après montage » qui bascule toutes les
      couleurs de l'étape.
- [x] Marques de couleur sans pièce (§5.4) : même choix (cas typique de la peinture d'un sous-ensemble).
- [x] Établi (`lib/features/workbench/`, étape en cours, reprise) : l'étape se lit en trois temps :
      **À peindre avant** (sur grappe) ; **À assembler** (pièces montées à nu signalées) ; **À peindre après
      assemblage** (couleurs reportées à cette étape, y compris depuis des étapes précédentes, avec les pièces
      concernées). La coche « peinte » existante (`PlacementColours.isPainted`) sert dans les deux cas.
- [x] Données (proposition, à confirmer au plan) : champ facultatif `paintAfterStepZoneId` dans
      `PlacementColours` et `ColourMarks` (vide = avant montage ; rempli = après l'assemblage de cette étape,
      l'étape de la pose ou une suivante). Migration `schemaVersion` + 1 : poses existantes en « avant », sans
      perte. Supprimer une étape cible remet ses reports sur l'étape de la pose (à valider au plan).
- [x] Sans effet sur la liste d'achats (brique 8) ni sur les variantes (brique 9 : on change la teinte, pas le
      moment).
- [x] Mettre à jour `docs/specs_lecture_auto.md` (§5.3, §5.4, §6), `docs/decisions.md` et les `CLAUDE.md` de
      `placements` et `workbench`. S'appuie sur la vue d'étape livrée par les lots 3 et 4 (`ZoomableView` /
      `ZoomScope`, `manual/notes.dart`, bouton « Notes » et interrupteurs de l'en-tête à l'établi) : la relire au
      plan pour y loger le choix « Avant | Après montage » sans surcharger l'en-tête.

Livré le 09/12/2026 (build 6) : `paintAfterStepId` (une étape, pas une zone) sur `PlacementColours` et
`ColourMarks`, migration 25 → 26 (testée sur une copie de la base de la tablette : 71 couleurs et 41 marques en
« avant »). Recommandations retenues par Eric : lignes « Quand peindre » sous la grille du sélecteur ; « Toute
l'étape après montage » dans le panneau de l'écran Pastilles, sous le titre « Dans cette étape » (le panneau est
trop étroit pour la ligne du titre) ; marques reportées sans case « peinte ». Étape cible supprimée → reports sur
l'étape de la pose ; étape cible fusionnée → étape gardée.

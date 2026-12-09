# ScaleShade — retouches d'ergonomie (après la V1)

Liste tenue avec Eric. Un lot = une session Claude Code : lire le lot, proposer le plan, puis coder. Cocher le
lot une fois validé sur la tablette, puis le résumer en une ligne dans « Lots livrés » (le détail des décisions
va dans `docs/decisions.md`). Maquettes : https://claude.ai/artifact/NZnAztg41jnfQzCivNxM1S, copies dans
`docs/screens/*_lot*.dc.html`.

## Lots livrés

| Lot | Contenu | Livré | Repères |
| --- | --- | --- | --- |
| 1 | Bandeaux : disparition seule au bout de 6 s, y compris avec « Annuler » ; retirés en changeant d'entrée du rail | 09/12/2026 | utilitaire unique dans `lib/core/widgets/` |
| 2 | Écran Apprentissage (entrée du rail tout en haut, export `.zip`), écran Repères supprimé ; version et date du build en bas du rail | 09/12/2026 | `Apprentissage_lot2.dc.html` ; `lib/core/app_info.dart` |
| 3 | Pastilles posées de taille fixe à l'écran quand on zoome ; cadres des marques à l'échelle de la page | 09/12/2026, build 3 | `lib/core/widgets/zoom_scope.dart` ; Eric garde la taille fixe telle quelle |
| 4 | Notes prises pendant la pose (outils « Peinture \| Pièce \| Notes », barre de notes sur la page) ; onglet Notice réduit à l'import ; notes modifiables à l'établi ; traits d'épaisseur fixe | 09/12/2026, build 4 | `lib/features/manual/notes.dart` ; `Pastilles_notes_lot4.dc.html`, `Notice_lot4.dc.html` |
| 5 | Écran « Commandé » séparé de la liste d'achats (chiffre sur le rail, réception par ligne ou par commande) ; export limité aux articles à acheter | 09/12/2026 | `Achats_lot5.dc.html`, `Commande_lot5.dc.html` |
| 6 | Peinture avant ou après montage, choix par couleur à la pose ; établi en trois temps | 09/12/2026, build 6 | `paintAfterStepId`, migration 25 → 26 |

## Lot 7 — Renvois d'étape et sous-ensembles dans la saisie des pastilles

Demandé par Eric le 09/12/2026. Constat : certaines étapes (souvent des sous-ensembles : échappement, rétroviseurs,
aileron) pourraient être montées bien plus tôt que leur numéro, par exemple en même temps que des pièces de même
couleur d'une étape antérieure. Les notices dessinent déjà les dépendances : un sous-ensemble fait plus tôt
réapparaît là où il est rattaché, avec son renvoi (③ cerclé, flèche « de l'étape 3 »). Eric veut **d'abord saisir
ces renvois pendant la pose**, puis construire le planning dessus (lot 8). Rien n'est deviné.
Maquette : `docs/screens/PastillesEtape_lot7.dc.html`.

- [ ] Écran Pastilles : nouvel outil **« Étape »**, outils **« Peinture | Pièce | Étape | Notes »**. Avec « Étape »,
      Eric tape le numéro de l'étape reprise sur le pavé numérique (le même que l'outil Pièce), puis touche
      **le renvoi imprimé** sur la notice : un **renvoi** est créé dans l'étape en cours (« reprend l'étape 8 »).
      Refusé avec un message clair si le numéro n'existe pas ou n'est pas antérieur à l'étape en cours. Un renvoi
      se déplace et se supprime comme une marque de couleur.
- [ ] Affichage du renvoi sur la page : petit repère carré « ↩ 8 », taille fixe à l'écran (comme les pastilles du
      lot 3), masqué avec l'interrupteur « Pastilles ». Le cadre du renvoi reste à l'échelle de la page (il encadre
      un élément imprimé).
- [ ] Panneau « Dans cette étape » : ligne « Reprend l'étape 8 » par renvoi (toucher = aller à l'étape 8), et case
      **« Sous-ensemble à part »** : l'étape part de pièces en vrac et ne continue pas la précédente. Une étape sans
      renvoi suit directement celle d'avant (règle d'Eric) ; seule la case marque le début d'un sous-ensemble.
- [ ] Établi (étape en cours, arrivée sur une étape) : rappel « Reprend l'étape 8 : avoir le sous-ensemble prêt »,
      et sur une étape « Sous-ensemble à part », la mention « Sous-ensemble : ne continue pas l'étape précédente ».
      Aucun changement d'ordre à ce lot.
- [ ] Données (proposition, à confirmer au plan ; vérifier les noms réels des tables d'étapes, `paintAfterStepId`
      pointe sur une étape) : nouvelle table `StepLinks` (`id`, `stepId` = étape qui reprend, `fromStepId` = étape
      reprise, rectangle `x`, `y`, `w`, `h` en fractions de la page, `createdAt`), suppression en cascade avec l'une
      ou l'autre étape ; booléen `startsSubassembly` sur l'étape (faux par défaut). Migration `schemaVersion` + 1,
      sans effet sur les données existantes. Étapes fusionnées : renvois rattachés à l'étape gardée.
- [ ] Règle des sous-ensembles pour le lot 8 : déjà notée dans `docs/decisions.md` (« Sous-ensembles et
      planning ») ; rien à coder ici.
- [ ] Export d'apprentissage : à trancher au plan, ajout ou non d'une classe `step_ref` pour les renvois (change le
      format du `.zip`, à signaler dans l'écran Apprentissage si oui).
- [ ] Mettre à jour `docs/specs_lecture_auto.md` (§5, §6), `docs/decisions.md`, les `CLAUDE.md` de `placements`,
      `steps` et `workbench`.

## Lot 8 — Planning en arbre de montage et séances de peinture par couleur (écran 8)

Demandé par Eric le 09/12/2026, à faire après le lot 7. Constat : les étapes posées donnent tout ce qu'il faut pour
s'organiser ; Eric veut voir la structure du montage, cliquer sur une étape, **anticiper** (peindre en une fois des
pièces de même couleur prévues à des étapes éloignées, monter plus tôt un sous-ensemble) sans jamais peindre trop
tôt ce qui se peint après montage. L'écran 8 « Pièces peintes » (`workbench/painted_parts_screen.dart`) a déjà un
filtre « une couleur, toutes étapes, en une session », mais il ignore le lot 6 et oblige à passer par la boîte de
dialogue de chaque pièce.

Décisions d'Eric (09/12/2026) : **arbre de montage** (remplace une première idée de grille couleurs × étapes) ;
**séances par couleur** ; **pas de dates ni de temps de séchage** pour l'instant ; **une maquette à la fois** ;
notices de **20 à 40 étapes**, le défilement horizontal convient.
Maquettes dans `docs/screens/` : `Planning_lot8` (ordre de la notice, étape 8 choisie, « Marquer terminée »),
`PlanningAvance_lot8` (6–8 avancé et terminé avant la 4, filtre H12), `Seance_lot8` (séance H12).

- [ ] Écran 8 : nouvel onglet **« Planning »** à côté de « Par grappe | Par couleur | Liste » (ouvert par défaut ?
      à trancher au plan). **Arbre de montage** : ligne principale en haut, sous-ensembles en dessous (renvois et
      « Sous-ensemble à part » du lot 7) avec une flèche vers l'étape qui les reprend. Chaque étape est une case
      cliquable : numéro de notice, petites pastilles de ses couleurs, état (terminée, en cours, à faire), choisie
      = contour orange. **Défilement horizontal** ; l'étape en cours est visible à l'ouverture.
- [ ] Panneau de l'étape choisie : ses couleurs (avant / après montage), « même couleur à l'étape N »,
      « Avancer … après l'étape… » (si elle fait partie d'un sous-ensemble), « Ouvrir l'étape N », et
      **« Marquer terminée »** pour n'importe quelle étape, quel que soit l'ordre.
- [ ] **Étapes terminées dans le désordre** (demandé par Eric le 10/12/2026) : Eric peut monter et valider
      l'étape 8 avant la 4. L'avancement ne se lit plus « jusqu'à l'étape en cours » mais **étape par étape** :
      l'arbre montre la 8 terminée pendant que la 4 est en cours ; l'« étape en cours » de l'établi devient la
      première étape non terminée dans l'ordre de montage personnel, et « Ouvrir l'étape N » permet de travailler
      sur une autre. Si l'étape validée dépend d'étapes non terminées (étapes précédentes de son sous-ensemble,
      ou étape reprise par un renvoi), l'appli le signale et propose de les valider aussi, sans bloquer. La
      question à l'arrivée sur une étape (couleurs non peintes) vaut pour toute étape ouverte, pas seulement la
      suivante.
- [ ] **Filtre par couleur** au-dessus de l'arbre : fait ressortir les étapes qui utilisent cette couleur ; le
      panneau résume ce qui se peint ensemble et ouvre la séance.
- [ ] **Ordre de montage personnel** : « Avancer 6–8 après l'étape… » déplace un sous-ensemble **en bloc** et ne
      propose que les places possibles (avant l'étape qui le reprend). Les étapes gardent leur numéro de notice
      (mention « avancé ») ; l'établi suit l'ordre personnel ; ligne « Ton ordre de montage » avec « Revenir à
      l'ordre de la notice ». Les reports « après montage » suivent leur étape.
- [ ] **Séance d'une couleur** (depuis le filtre ou le panneau) en trois groupes : **Prêt à peindre** (couleur
      « avant montage » non peinte, toutes étapes, y compris futures) ; **Après montage** (disponible dès que **l'étape
      cible est terminée**, quel que soit l'ordre ; sinon grisé avec « après l'étape N ») ; **Déjà peint**. Un toucher sur une
      pièce coche ou décoche cette couleur (plus de boîte de dialogue) ; une pièce cochée reste à sa place jusqu'à
      la fin de la séance ; « Tout marquer peint » (souligné) sur « Prêt à peindre », avec bandeau « Annuler » ;
      action principale « Terminer la séance ». Même coche qu'aujourd'hui (`PlacementColours.isPainted`) : l'établi
      voit ces pièces comme peintes en arrivant à leur étape (`dueOnArrival`, `arrival_dialog.dart`).
- [ ] Marques de couleur sans pièce (`ColourMarks`) : visibles dans le panneau et la séance (« sous-ensemble,
      étape N »), sans case à cocher (lot 6).
- [ ] Corriger aussi les autres vues de l'écran 8 pour le lot 6 : une couleur « après montage » dont l'étape
      cible n'est pas terminée n'est plus « plus tard » mais « après l'étape N » (nouvel état ou libellé, à trancher au plan ;
      la légende du panneau suit).
- [ ] Données : arbre, filtre et séance sont calculés (`painted_parts.dart`, `KitProgress`) ; seul l'ordre de
      montage personnel ajoute un champ sur l'étape (vide = ordre de la notice), donc une migration. « Terminée »
      existe déjà par étape (`BuildStep`) : vérifier au plan tout ce qui suppose aujourd'hui une progression dans
      l'ordre (`KitProgress.current`, `dueOnArrival`, `blocking`, `meanwhile`, `upcoming`, Reprise).
- [ ] Mettre à jour `lib/features/workbench/CLAUDE.md`, `docs/decisions.md` et `docs/screens.md` (écran 8).

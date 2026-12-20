# ScaleShade — retouches d'ergonomie (après la V1)

Liste tenue avec Eric. Un lot = une session Claude Code : lire le lot, proposer le plan, puis coder. Cocher le
lot une fois validé sur la tablette, puis le résumer en une ligne dans « Lots livrés » et **retirer son détail
de ce fichier** (le détail des décisions va dans `docs/decisions.md`) : ce fichier reste court.
Maquettes : copies dans `docs/screens/*_lot*.dc.html`.

## Lots livrés

Lots 1 à 13 livrés et validés ; leur détail est dans `docs/decisions.md` et `docs/screens/`.

| Lot | Contenu | Livré | Repères |
| --- | --- | --- | --- |
| 1 | Bandeaux : disparition seule au bout de 6 s, y compris avec « Annuler » ; retirés en changeant d'entrée du rail | 09/12/2026 | utilitaire unique dans `lib/core/widgets/` |
| 2 | Écran Apprentissage (entrée du rail tout en haut, export `.zip`), écran Repères supprimé ; version et date du build en bas du rail | 09/12/2026 | `Apprentissage_lot2.dc.html` ; `lib/core/app_info.dart` |
| 3 | Pastilles posées de taille fixe à l'écran quand on zoome ; cadres des marques à l'échelle de la page | 09/12/2026, build 3 | `lib/core/widgets/zoom_scope.dart` ; Eric garde la taille fixe telle quelle |
| 4 | Notes prises pendant la pose (outils « Peinture \| Pièce \| Notes », barre de notes sur la page) ; onglet Notice réduit à l'import ; notes modifiables à l'établi ; traits d'épaisseur fixe | 09/12/2026, build 4 | `lib/features/manual/notes.dart` ; `Pastilles_notes_lot4.dc.html`, `Notice_lot4.dc.html` |
| 5 | Écran « Commandé » séparé de la liste d'achats (chiffre sur le rail, réception par ligne ou par commande) ; export limité aux articles à acheter | 09/12/2026 | `Achats_lot5.dc.html`, `Commande_lot5.dc.html` |
| 6 | Peinture avant ou après montage, choix par couleur à la pose ; établi en trois temps | 09/12/2026, build 6 | `paintAfterStepId`, migration 25 → 26 |
| 7 | Renvois d'étape saisis à la pose (outil « Étape », « ↩ 8 » de taille fixe), case « Sous-ensemble à part », rappel à l'établi ; marques de couleur déplaçables ; classe `step_ref` à l'export | 10/12/2026, build 7, validé | `StepLinks`, `startsSubassembly`, migration 26 → 27 ; `PastillesEtape_lot7.dc.html` |
| 8 | Planning en arbre de montage déduit des renvois (Revell et Platz, sous-ensemble repris plusieurs fois), étapes terminées dans le désordre avec garde-fou, ordre de montage personnel ; filtre par couleur, séance d'une couleur, état « après l'étape N » | 10/12/2026, build 9, validé | `mountAfterStepId`, migration 27 → 28 ; `assembly_tree.dart`, `planning_view.dart`, `colour_session.dart` ; `Planning_lot8`, `PlanningAvance_lot8`, `Seance_lot8` |
| 9 | Rail regroupé par famille : « Maquettes » (En cours, Réserve) et « Peintures » (Stock, Catalogue, Achats, Commandé), Apprentissage en bas ; sélection par trait orange de 3 px ; terminées en onglet d'En cours ; « stock de boîtes » devient « réserve » | 10/12/2026, build 12, validé | `home_shell.dart`, `KitsScope` ; rail de `Etabli_lot10.dc.html` |
| 10 | Établi refondu : on entre par le planning (variante A) ; onglets Planning / Par grappe / Par couleur / Liste ; filtre en pastilles ; arbre en bandeau glissé au doigt (sous-ensembles en tirets, « 6–8 → 9 ») ; panneau de l'étape (« Ouvrir l'étape N ») et « À prévoir » ; Reprise et écran 8 à part supprimés | 10/12/2026, build 13, validé | `workbench_screen.dart`, `ahead_panel.dart`, `painted_parts_view.dart` ; `Etabli_lot10.dc.html` |
| 11 | Assemblage sans peinture (`paintFree`) et prêt à monter (`readyToMount`) : icône `Icons.extension` sur les cases de l'arbre, « prêt » dans la case (« prêt à monter » dans la légende), filtre « Assemblage seul », groupe « À monter sans attendre » (3 étapes + « Voir les N étapes sans peinture ») ; une marque de couleur « avant montage » ne compte comme à peindre que si aucune pièce de l'étape n'a sa couleur | 10/12/2026, build 14, validé | `kit_progress.dart`, `ahead_panel.dart`, `planning_view.dart` ; `Assemblage_lot11.dc.html` |
| 12 | Planning : étapes bloquées par une peinture à acheter (« ✕ 99 » ou camion si commandée dans la case), filtre « Bloquées », ligne « Bloquée : il manque… » dans le panneau, « À prévoir » dit ce que débloque chaque achat ; mélanges et codes sans peinture jamais « à acheter » | 10/12/2026, build 15, validé | `SwatchReview.toBuy`, `KitProgress.reachable` / `blockedBy` / `unblocks`, sans migration |
| 13 | Libellés : groupe « Peintures » du rail devenu « Atelier », « Catalogue » devenu « Nuancier » partout dans l’appli (rail, titres, « Gérer le nuancier », « Ajouter au nuancier », « à lier au nuancier »…) ; identifiants de code inchangés | 13/12/2026, build 17, validé | `home_shell.dart` ; `test/rail_labels_test.dart` (tient sur une ligne à 1,3) ; rail de `Planches_decal.dc.html` |

## Lots à faire

### Lot 14 — Solidité des décalques et découpage des gros écrans

Relevé à l'analyse du code du 20/12/2026 (commits 10b, 10c-1). Pas de changement visible pour Eric : pas de
maquette ni de migration. **Livré le 20/12/2026, build 24 installé sur la tablette : en attente de validation.** Écart : un double
« Annuler » doublait les couleurs (pas de clé unique), il ne faisait pas échouer l'annulation.

- [x] **Annulation d'un retrait de décalque** (`DecalRepository.restore`, `decal_repository.dart`) : la pose est
  réinsérée en `insertOrIgnore`, mais ses couleurs « peint à la place » sont réinsérées sans condition. Si la pose
  existe déjà (double « Annuler »), l'insertion des couleurs peut échouer sur un doublon et annuler toute la
  transaction. N'insérer les couleurs que si la pose vient d'être recréée (ou insérer aussi en `insertOrIgnore`).
  Test : appeler `restore` deux fois de suite.
- [x] **Flux des décalques posés** (`DecalRepository.watchPlacedDecals`) : la première requête passe avant
  l'abonnement à `tableUpdates` ; une modification faite pendant ce court moment peut ne jamais s'afficher.
  S'abonner d'abord (ou passer par un `watch()` drift sur la jointure, plus les couleurs et remplacements).
- [x] **Fichiers trop gros** : `placement_screen.dart` (≈ 2 500 lignes), `planning_view.dart` (≈ 64 Ko),
  `step_screen.dart` (≈ 38 Ko). Sortir l'outil « Décal » de l'écran de pose dans son propre fichier
  (`placements/decal_tool.dart` : pavé, pose, lien au marquage final, menu d'un décalque) et la partie
  décalques/marquage final de l'écran d'étape (`workbench/`). Découpage à comportement identique, tests existants
  au vert avant et après ; mettre à jour les `CLAUDE.md` des fonctionnalités. Fait par fichiers `part` (mixins
  de l'état de l'écran) : `placements/decal_tool.dart`, `workbench/step_marking.dart`, et en plus
  `workbench/planning_marking.dart` (cases « MF », losange, ligne de séance, panneau du marquage).

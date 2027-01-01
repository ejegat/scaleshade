# ScaleShade — retouches d'ergonomie (après la V1)

Liste tenue avec Eric. Un lot = une session Claude Code : lire le lot, proposer le plan, puis coder. Cocher le
lot une fois validé sur la tablette, puis le résumer en une ligne dans « Lots livrés » et **retirer son détail
de ce fichier** (le détail des décisions va dans `docs/decisions.md`) : ce fichier reste court.
Maquettes : copies dans `docs/screens/*_lot*.dc.html`.

## Lots livrés

Lots 1 à 17 livrés et validés ; leur détail est dans `docs/decisions.md` et `docs/screens/`.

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
| 14 | Solidité des décalques (annulation d'un retrait, flux des décalques posés) ; écrans de pose, d'étape et de planning découpés une première fois (`part`) | 20/12/2026, build 24, validé avec le build 25 | `DecalRepository.restore`, `watchPlacedDecals`, `step_marking.dart` |
| 15 | Décalques : nouvelle couleur d'un abîmé limitée au schéma actif ou à tous, repère relié compté une fois, couleur unique par décalque ; vernis brillant et assouplissant nécessaires tant qu'il reste un décalque à poser, vernis mat jusqu'à la fin de l'étape ; planning en fichiers séparés | 30/12/2026, build 25, validé | migration 34 → 35 ; `decalSuppliesNeeded`, `planning_*.dart` |
| 16 | Écran de pose : un fichier et une classe par outil (`PlacementTool`), sans changement visible ; « Annuler » d'une pièce ou d'une grappe recréée à la main donne un message ; étapes vides trouvées en une requête | 30/12/2026, build 26, validé | `placement_tool.dart`, `test/placement_screen_test.dart` ; « Technique » de `docs/decisions.md` |
| 17 | Planning par séances : vue « Séances » par défaut (montage puis peinture, couleurs regroupées), arbre par séance à côté de l'arbre par étape, case « peinte » sur les marques sans pièce, suggestions « Monter d'abord, peindre ensuite » | 01/01/2027, builds 32 à 34, validé | `docs/specs_seances.md` ; `session_*.dart`, `kept_before.dart` ; migrations 39 et 40 |

## Lots à faire

### Lot 18 : sauvegarde et restauration (détail : `docs/specs_sauvegarde.md`)

- [x] **18a** : sauvegarder toutes les données dans un `.zip` vérifié, entrée « Sauvegarde » du rail. Validée
      le 01/01/2027, build 35.
- [ ] **18b** : restaurer, reprise après coupure, retour en arrière. Codée le 01/01/2027, build 36 ; à essayer dans la
      version de test, puis à valider.
- [ ] **18c** : rappel au bout de 30 jours, copie de la base avant une migration.

### Sujets notés, à décider avec Eric avant d'en faire un lot

- ergonomie de la pose guidée, qu'Eric trouve « un peu bizarre » (ce qui gêne reste à préciser) ;
- écran de pose et ses dialogues au style « Nuancier » (dernier écran à y passer).

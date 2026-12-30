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

### Lot 15 — Décalques : couleurs ajoutées, comptes, produits ; découpage du planning

Relevé à l'analyse du code du 20/12/2026 au soir (commits 10c-2, 10d-1, 10d-2, lot 14).
**Livré le 30/12/2026 (build 25, migration 35) : en attente de validation.** Notes :
- la liste d'achats écartait déjà les maquettes terminées ; la règle « tant qu'il reste un décalque à poser » a été
  ajoutée pour les maquettes en cours. Le vernis mat, qui vient après les décalques, reste nécessaire jusqu'à ce
  que l'étape ou le marquage final soit terminé (choix d'Eric, 30/12/2026) ;
- les onglets Par grappe / Par couleur / Liste étaient déjà à part (`painted_parts_view.dart`) ; `planning_view.dart`
  passe à ≈ 530 lignes, le reste dans six fichiers `planning_*.dart` ;
- `placement_screen.dart` n'est pas découpé : à faire dans une session à part.

- [x] **« + Nouvelle couleur » dans un autre schéma** (`workbench/decal_block.dart`, `_DamagedDialog`) : la boîte
  de couleur laisse choisir un schéma ; si ce n'est pas le schéma actif, la couleur est créée mais n'apparaît pas
  dans la liste à cocher (`_palette` = couleurs du schéma actif) et `_close` ne la retire pas (il ne parcourt que
  ces mêmes couleurs) : elle reste orpheline dans la palette, marquée `addedForDecal`. Imposer le schéma actif (ou
  « tous schémas ») à la création, et retirer les couleurs de `_created` non gardées par leur id, sans passer par
  le schéma résolu. Test : créer une couleur, fermer sans la garder, la palette n'a plus la couleur.
- [x] **Repères reliés comptés deux fois** (`stock/decal_sheets.dart`, `_aftermarket()` et `leaving()`) : un repère
  du marquage final relié à une étape (`linkedPlacementId` non nul) est compté en plus de sa pose à l'étape. La
  fiche de la planche (« N posés ») et la confirmation avant de retirer une planche d'une maquette annoncent trop
  de décalques. Ne compter que les poses non reliées. Test : une pose à l'étape + son repère relié = 1.
- [x] **Clé unique sur `decal_placement_colours`** (pose, couleur) : sans elle, une couleur peut être rattachée deux
  fois au même décalque (c'est ce qui doublait les couleurs au double « Annuler », corrigé au lot 14 dans
  `restore()`). Ajouter `uniqueKeys` à la table, avec une migration qui supprime d'abord les doublons éventuels ;
  à grouper avec la prochaine évolution du schéma si une autre arrive avant.
- [x] **Produits de décalques toujours nécessaires** (`needs/kit_needs.dart`, `withDecals`) : vernis brillant,
  vernis mat et assouplissant comptent dès qu'un décalque est placé sur la notice, même quand tous sont posés (ou
  traités) et la maquette terminée. Vérifier d'abord si la liste d'achats écarte déjà les maquettes terminées ; sinon,
  ne compter les produits que s'il reste au moins un décalque à poser (`!done`) dans le schéma actif.
- [x] **Découper `workbench/planning_view.dart`** (≈ 1 960 lignes, il a grossi malgré `planning_marking.dart`) en
  vrais fichiers séparés (widgets et fonctions pures, pas seulement des `part`) : par exemple l'arbre de montage,
  les onglets Par grappe / Par couleur / Liste, et le panneau de l'étape. Comportement identique, tests existants
  au vert avant et après, `CLAUDE.md` de `workbench/` à jour. `placements/placement_screen.dart` (≈ 2 000 lignes)
  ensuite, si le premier découpage se passe bien.

### Lot 16 — Écran de pose découpé par outil, petites solidités

Relevé à la relecture du code du 30/12/2026. **À faire après la validation du build 25, avant la brique 9.** Pas de
changement visible pour Eric, pas de maquette ni de migration.

- [ ] **Découper `placements/placement_screen.dart`** (≈ 2 000 lignes, plus `decal_tool.dart` en `part`) en vrais
  fichiers séparés : un par outil (Peinture, Pièce, Étape, Décal, Notes), avec son panneau et son état (chiffres
  tapés, élément à déplacer, choix en cours). L'écran garde l'étape et la page montrées, l'outil choisi et ce qui
  reste d'une étape à l'autre (couleur choisie). `_StepView` (18 champs) devient une classe publique dans son propre
  fichier ; chaque outil ne reçoit que ce qu'il utilise. Comportement identique, tests existants au vert avant et
  après, `CLAUDE.md` de `placements/` à jour.
- [ ] **« Annuler » qui échoue sans message** (`parts/parts_screen.dart`) : grappe ou pièce supprimée, recréée à la
  main, puis « Annuler » : `addSprue` / `addPart` lèvent `DuplicateSprueException` / `DuplicatePartException`, que
  personne n'attrape. Afficher le même message qu'à l'ajout. Test : supprimer, recréer, annuler.
- [ ] **`removeEmptySteps`** (`steps/step_repository.dart`) : une requête de zones par étape ; trouver les étapes
  sans zone en une seule requête, puis un seul `releasePaintAfter` et une seule suppression. Les tests existants
  suffisent (page supprimée, étape de marquage sans page).

Vu et laissé tel quel :
- `renumberSteps` fait deux mises à jour par étape : voulu, les numéros sont uniques par maquette ; `hasOwnSteps`
  s'arrête à la première réponse positive ; les noms de photos ont déjà un compteur en plus de l'heure ;
  l'orientation est fixée dans le manifeste et dans `main.dart`, sans conséquence ;
- `colour_table_screen.dart`, `steps_screen.dart`, `zone_editor.dart` (≈ 1 000 lignes chacun) : à découper le jour
  où on les modifie ;
- **signature de l'APK : ne pas changer de clé.** Android refuse une mise à jour signée autrement ; il faudrait
  désinstaller, ce qui efface les données d'Eric. Garder une copie de la clé debug hors du dépôt ; vraie clé
  seulement pour une distribution, ou après un export / import des données.

# ScaleShade — retouches d'ergonomie (après la V1)

Liste tenue avec Eric. Un lot = une session Claude Code : lire le lot, proposer le plan, puis coder. Cocher le
lot une fois validé sur la tablette, puis le résumer en une ligne dans « Lots livrés » et **retirer son détail
de ce fichier** (le détail des décisions va dans `docs/decisions.md`) : ce fichier reste court.
Maquettes : copies dans `docs/screens/*_lot*.dc.html`.

## Lots livrés

Lots 1 à 11 livrés et validés ; leur détail est dans `docs/decisions.md` et `docs/screens/`.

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

## Lot 12 — Planning : signaler les étapes bloquées par une peinture manquante au stock

Demandé par Eric le 10/12/2026, à faire après le lot 11 (livré). Constat : une étape peut être atteignable (rien
d'autre à monter avant elle) mais attendre une peinture qu'Eric n'a pas. Aujourd'hui, « À prévoir » ne montre
les couleurs manquantes que pour l'étape en cours et la suivante (`missingColours`, `ahead_panel.dart`), sans
repère dans l'arbre. Eric veut voir **quelles étapes attendent un achat**, pour savoir quoi commander en premier
et quoi monter en attendant.

**Avant de commencer : finir la clôture du lot 11.** Le lot est validé mais `appBuild` est resté à 13,
`docs/decisions.md`, `lib/features/workbench/CLAUDE.md` et `docs/screens.md` ne parlent pas encore de
`paintFree`, `readyToMount`, du filtre « Assemblage seul » ni de « À monter sans attendre ». Les mettre à jour
(build 14) avant de coder le lot 12.

Définitions, à partir de ce qui existe déjà (rien de nouveau à stocker) :
- **Atteignable** : non terminée, et les étapes juste avant elle sont terminées (`tree.previousOf`, fin de
  chaque sous-ensemble repris `tree.takenUpAt`), comme `readyToMount` du lot 11 mais **sans** la condition
  `paintFree`. À extraire en `KitProgress.reachable(stepId)` et à réutiliser dans `readyToMount`.
- **Bloquée par une peinture manquante** : atteignable, et au moins une couleur de `dueOnArrival(stepId)` (avant
  montage non peinte, ou « après » d'une étape terminée montée dessus) a le statut `SwatchStatus.missing` dans
  `resolveScheme` (aucun pot de la peinture choisie ou proposée, ni d'équivalent en stock ; un pot vide compte
  comme manquant, `hasPot`). Ne pas refaire ce calcul : `resolveScheme` est la seule source, comme pour la liste
  d'achats.
- **Exclus** : les mélanges et les deux couches (`isMixCode`, `isCoatsCode`) ne sont **jamais** manquants
  (`docs/decisions.md` : « Mélanges jamais comptés manquants », sans lien au stock en V1). Les codes sans peinture
  du catalogue (`KitNeeds.unlinked`) ne sont pas « à acheter » mais « code sans peinture » : les afficher à part
  (« lier au catalogue »), sans les compter comme achats. **Défaut actuel à corriger** : `reviewSwatch` donne le
  statut `missing` à toute pastille sans peinture liée, donc `missingColours` (« À prévoir ») compte aujourd'hui
  les mélanges et les codes sans peinture comme des couleurs manquantes.
- Une étape bloquée n'est jamais `paintFree` ni prête à monter (lot 11) : les deux repères ne se cumulent pas.
- **Commandée** : la ligne de la peinture est dans « Commandé » (`purchaseListProvider` →
  `lineOfPaint(paintId)?.isOrdered`, commande « à la place » comprise via `insteadOf`). L'étape reste bloquée,
  avec « commandée » au lieu de « manque ».

À faire :
- [ ] **Repère sur les cases de l'arbre** (étapes bloquées seulement) : libellé « manque 99 » (« manque 99, 302 »
      au-delà d'une couleur : « manque 2 couleurs ») ou « commandée », avec l'icône du statut manquant
      (`StatusTone.missing`) ou commandé (`StatusTone.ordered`). Jamais la couleur seule. Les étapes non
      atteignables n'ont pas de repère.
- [ ] **Filtre « Bloquées »** dans `_ColourFilter`, après « Assemblage seul » : même onglet souligné, choix unique
      avec « Toutes », « Assemblage seul » et les couleurs ; fait ressortir les étapes bloquées et grise les
      autres. Texte du bandeau : « Bloquées : N étapes attendent un achat ».
- [ ] **Panneau de l'étape** (`_StepPanel`) : ligne « Bloquée : il manque 99 (avant montage) » (ou « 99 commandée »)
      avec « Voir la liste d'achats » souligné (`openShoppingList`). Pas de bouton « Ajouter à la liste » : la
      liste est calculée, une peinture manquante d'une maquette en cours y est déjà (`purchaseList`).
      « Ouvrir l'étape N » reste l'action principale : jamais de blocage dur.
- [ ] **« À prévoir »** (`_Missing`) : élargir de « étape en cours et suivante » à **toutes les étapes
      atteignables**, et dire ce que chaque achat débloque, trié par nombre d'étapes débloquées :
      « 99 débloque les étapes 1 et 2 · 302 l'étape 2 », avec « commandée » le cas échéant ; un seul « Liste
      d'achats ». Au-delà de 3 peintures : « et N autres » qui active le filtre « Bloquées ».
- [ ] « À monter sans attendre » (lot 11) reste juste dessous, pour proposer quoi faire en attendant.
- [ ] Données : aucune migration ; `KitProgress` reçoit le `ResolvedScheme` (ou une fonction « manquante »)
      plutôt que d'aller lire le stock lui-même. Tests : étape bloquée, commandée, débloquée après « Reçu »,
      pot vide, équivalent en stock (non bloquée), mélange (non bloquée), code sans peinture, étape non
      atteignable sans repère, étape terminée dans le désordre.
- [ ] Mettre à jour `lib/features/workbench/CLAUDE.md`, `docs/decisions.md`, `docs/screens.md` (établi), `appBuild`
      (15).

## Lot 13 — à venir

Remarques d'Eric à ajouter ici.

# ScaleShade — retouches d'ergonomie (après la V1)

Liste tenue avec Eric. Un lot = une session Claude Code : lire le lot, proposer le plan, puis coder. Cocher le
lot une fois validé sur la tablette, puis le résumer en une ligne dans « Lots livrés » et **retirer son détail
de ce fichier** (le détail des décisions va dans `docs/decisions.md`) : ce fichier reste court.
Maquettes : copies dans `docs/screens/*_lot*.dc.html`.

## Lots livrés

Lots 1 à 8 livrés et validés ; leur détail est dans `docs/decisions.md` et `docs/screens/`.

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

## Lot 9 — Rail regroupé par famille

Codé le 10/12/2026 (build 12), à valider sur la tablette.

Demandé par Eric le 10/12/2026. Constat : le rail (Apprentissage, Maquettes, Stock, Achats, Commandé, Catalogue)
fait fourre-tout, sans ordre lisible. Proposition validée par Eric telle quelle : deux familles, Apprentissage
en bas.

```
[logo]
Maquettes            ← petit titre gris
  En cours           (ex-« Maquettes »)
  Réserve            (nouveau)
────────
Peintures            ← petit titre gris
  Stock
  Catalogue
  Achats
  Commandé  [n]
   … espace …
────────
  Apprentissage
  v1.0.0 · build · date
```

- [ ] **Titres de groupe** « Maquettes » et « Peintures » : petits libellés gris, même style que les titres de
      filtres (« Type », « Marque », « État ») de l'écran Stock. Trait fin (1 px) entre les groupes, pas
      d'encadré. Les titres ne sont pas cliquables.
- [ ] **Ordre** : Maquettes → « En cours », « Réserve » ; Peintures → Stock, Catalogue, Achats, Commandé (ce que
      j'ai, ce qui existe, ce qui manque, ce qui arrive). Achats et Commandé restent dans Peintures tant que la
      liste d'achats ne contient pas de maquettes.
- [ ] **Apprentissage** descend en bas du rail, au-dessus de la version, séparé par un trait fin.
- [ ] **Sélection** : trait orange de 3 px sur le bord gauche + icône et libellé en blanc, à la place du fond
      arrondi actuel (règle Nuancier : pas de pilule, orange réservé à la sélection et à l'action principale).
      Les entrées non choisies restent gris clair. Zone de toucher ≥ 44 px par entrée.
- [ ] **« Maquettes » devient « En cours »** : même écran qu'aujourd'hui, limité aux maquettes commencées.
- [ ] **« Réserve »** : les boîtes achetées mais pas commencées. À vérifier au plan : existe-t-il déjà un état
      de maquette (non commencée / en cours / terminée) ? Si oui, « Réserve » ouvre la liste des maquettes
      filtrée sur « non commencée » (même écran, pas de nouvelle donnée) ; sinon, proposer le champ et la
      migration. Commencer une maquette de la réserve la fait passer dans « En cours ». Où vont les maquettes
      terminées : à trancher au plan.
- [ ] **Chiffre de « Commandé »** conservé (lot 5), placé en haut à droite de l'icône.
- [ ] Hauteur : le rail doit tenir sans défiler en paysage 1280×800 ; sinon réduire les espacements, pas les
      zones de toucher.
- [ ] Les bandeaux restent retirés en changeant d'entrée du rail (lot 1).
- [ ] Mettre à jour `docs/screens.md` (rail), `docs/decisions.md`, et la maquette : le rail est dessiné dans `docs/screens/Etabli_lot10.dc.html`.

## Lot 10 — Établi refondu : on entre par le planning

Demandé par Eric le 10/12/2026. Constat : depuis le lot 8, l'écran d'accueil de l'établi (cartes « Assemblage »,
« Peinture », « À faire maintenant ») ne colle plus à la façon de travailler. Le planning, qui est devenu la vue
centrale, n'est accessible que par le lien « Pièces peintes et grappes », ce qui n'a aucune logique. Eric veut
**entrer dans l'établi par le planning** et passer de là aux autres vues. Écran à refondre complètement, à faire
après le lot 9.

Maquette validée par Eric le 10/12/2026 : **variante A « arbre en bandeau, deux panneaux dessous »**
(canevas https://claude.ai/artifact/KmQ1W8YgFak3GA8MpDVaKi, artboard A ; la variante B « étapes en colonne »
est écartée). Copie dans `docs/screens/Etabli_lot10.dc.html` (rail du lot 9 compris).

```
← Shelby Mustang GT350H         Revell · 1/24      Fiche  Palette  Préparation
  Étape 1 sur 27 · 0 terminée · 3 couleurs peintes sur 85
  Planning | Par grappe | Par couleur | Liste          ← onglets de vue (FilterTabs)
──────────────────────────────────────────────────────────────────────────
Couleur : Toutes  ●99  ●302  ●90  ●9  ●91 …           ← filtre = pastilles + n/total
┌ arbre de montage : glisser à gauche / à droite ──────────────────────────┐
│ [1]──[2]──[3]──[4]──[5]──[9]──[10]──[11]──[12]──[13]──[16]── …           │
│            ┊6┊──┊7┊──┊8┊───┘                ┊14┊──┊15┊──┘               │
│            sous-ensemble 6–8 → repris à 9    sous-ensemble 14–15 → 16     │
└──────────────────────────────────────────────────────────────────────────┘
┌ Étape choisie (gauche) ─────────────┐ ┌ À prévoir (droite) ────────────┐
│ Étape 1 · couleurs avant / après    │ │ 3 couleurs manquent (ét. 1–2)  │
│ renvois, « même couleur à l'étape N »│ │   Liste d'achats               │
│ [▌ Ouvrir l'étape 1 ]  (SwatchButton)│ │ Pour prendre de l'avance :     │
│ Marquer terminée (souligné)          │ │   99 · pièce 30 (ét. 2) Séance │
└──────────────────────────────────────┘ └────────────────────────────────┘
```

- [ ] **Vue d'entrée = Planning** : ouvrir une maquette mène directement à l'arbre de montage du lot 8, avec
      l'étape en cours choisie et visible. L'ancien écran d'accueil (cartes Assemblage / Peinture / À faire
      maintenant) disparaît. Réutiliser l'arbre, le panneau, le filtre et la séance du lot 8
      (`assembly_tree.dart`, `planning_view.dart`, `colour_session.dart`) : c'est un changement de mise en page
      et de navigation, pas un nouveau calcul.
- [ ] **Onglets de vue en tête** : « Planning | Par grappe | Par couleur | Liste », en `FilterTabs`, juste sous
      le titre. Ce sont les vues de l'écran 8, remontées au niveau de l'établi ; le lien « Pièces peintes et
      grappes » est supprimé. La dernière vue choisie est-elle retenue par maquette ? À trancher au plan
      (proposition : toujours rouvrir sur Planning).
- [ ] **En-tête** : retour, nom de la maquette, marque · échelle, et une ligne d'avancement (« Étape 1 sur 27 ·
      0 terminée · 3 couleurs peintes sur 85 ») qui remplace les grands chiffres des cartes. Fiche, Palette,
      Préparation restent en actions soulignées à droite.
- [ ] **Filtre couleur = pastilles de la palette** : la rangée de pastilles de l'ancienne carte « Peinture »
      (numéro, code, peintes/total) devient le filtre par couleur au-dessus de l'arbre (lot 8). Toucher une
      pastille fait ressortir ses étapes et propose « Ouvrir la séance ». La rangée défile aussi au doigt si
      les couleurs ne tiennent pas sur une ligne.
- [ ] **Arbre dans un bandeau qu'on fait glisser** (demandé par Eric) : le bandeau a une hauteur fixe (≈ 180 px)
      et se parcourt **en glissant le doigt** à gauche et à droite (défilement horizontal natif, avec élan) ;
      le glissement ne doit pas être capté par la page ni par les onglets. À l'ouverture, le bandeau est
      positionné pour que l'étape en cours soit visible. Bord droit en fondu pour montrer qu'il y a une suite.
      Toucher une case la choisit (contour orange) et met à jour le panneau de gauche. Option à trancher au
      plan : bouton souligné « Étape en cours » pour y revenir après avoir défilé loin.
- [ ] **Esprit d'arbre conservé** (demandé par Eric) : ligne principale en haut ; chaque sous-ensemble sur une
      ligne en dessous, cases en tirets, placé sous les étapes qui précèdent sa reprise ; **un trait relie la
      dernière étape du sous-ensemble à l'étape qui le reprend**, avec une flèche (ex. 8 → 9, 15 → 16), et une
      légende « sous-ensemble 6–8 → repris à l'étape 9 ». Les étapes reprises par un renvoi (lot 7) et les
      sous-ensembles « à part » viennent des données du lot 7 ; rien n'est deviné. À vérifier au plan : deux
      sous-ensembles qui se chevauchent dans le temps passent sur deux lignes sous la ligne principale.
- [ ] **Panneau de l'étape choisie** (gauche, sous l'arbre) : contenu du lot 8 (couleurs avant / après
      montage, renvois, « même couleur à l'étape N », « Marquer terminée ») + l'action principale **« Ouvrir
      l'étape N »**, seul `SwatchButton` de l'écran.
- [ ] **Panneau « À prévoir »** (droite) : reprend « À faire maintenant » en plus court.
      - Couleurs manquantes **regroupées** en une ligne (« 3 couleurs manquent pour les étapes 1 et 2 ») avec
        un seul « Liste d'achats », au lieu d'une ligne rose par couleur. Statut porté par une icône +
        libellé (`StatusTone.missing`), pas par un fond rose.
      - « Pour prendre de l'avance » : une ligne par couleur avec « Séance » (ouvre la séance du lot 8) ; garder
        « Cocher peinte » seulement si la séance ne couvre pas ce besoin (à trancher au plan).
      - « Rien à peindre avant l'étape 1 : vous pouvez l'assembler » reste, en texte gris, quand c'est vrai.
- [ ] **Paysage 1280×800** : l'arbre et les deux panneaux tiennent sans défilement vertical de la page ; chaque
      panneau défile seul si besoin. Portrait : panneaux l'un sous l'autre.
- [ ] Vérifier au plan tout ce qui pointait vers l'ancien accueil (navigation depuis la liste des maquettes,
      Reprise, retour depuis une étape) et que la question à l'arrivée sur une étape (lot 8) se déclenche
      toujours.
- [ ] Mettre à jour `lib/features/workbench/CLAUDE.md`, `docs/screens.md` (établi, écran 8), `docs/decisions.md`
      (la maquette `docs/screens/Etabli_lot10.dc.html` est déjà dans le dépôt).

## Lot 11 — à venir

Remarques d'Eric à ajouter ici.

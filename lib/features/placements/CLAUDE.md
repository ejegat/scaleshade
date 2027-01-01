# placements/ — poses et écran Pastilles (7d)

Modèle (7d-1) :
- `PlacementRepository`. Une pose = une pièce dans une étape, sur une page ; une seule par (étape, page, pièce),
  rattachée à `stepId` + `pageId` (pas à la zone, recréée au recadrage).
- `addPlacement` crée la pièce tapée si elle n'est pas déclarée et ajoute la couleur à la pose existante ;
  `addColour`, `setColours` (garde « peinte » des couleurs gardées), `changePart` (fusionne avec la pose de l'autre
  pièce ; vers une pièce déjà posée, lui donne les repères), `changeColour`, `setPainted` (ids des **couleurs**),
  `movePlacement`, `removeColour` (la pose part avec sa dernière couleur), `deletePlacement`,
  `addColourMark`/`deleteColourMark`, `placePart`, `updateColourMark` ; une pièce reste déclarée sans pose.
- Providers : `placedPartsProvider` (`PlacedPart` : pose + couleurs + `labels`), `placementsProvider`
  (`PlacedSwatch` : une entrée par couleur, ce que l'établi compte), `colourMarksProvider`, `placedPartsOf`.
- Avant / après montage (lot 6) : `paintAfterStepId` sur `PlacementColours` et `ColourMarks` (null = avant) ;
  toujours lire par `effectivePaintAfter` / `paintAfterNote` (`paint_timing.dart` : étape disparue ou passée
  avant la pose → étape de la pose). `setColours(…, paintAfter:)` (sans `paintAfter`, les couleurs gardées
  gardent le leur), `setMarkPaintAfter`, `setStepPaintAfter` et `setColoursPaintAfter` (lot 17c) →
  `PaintAfterSnapshot` pour `restorePaintAfter`.
  `changePart` et l'annulation d'un retrait gardent le moment.
- Migration 20 → 21 : couleurs d'une même pièce fusionnées sur la 1re pose, doublon de couleur peint seulement si
  tous l'étaient, couleur sans pièce → marque de couleur.

Affichage :
- `step_page_view.dart` : une ancre par pose, ses pastilles côte à côte puis le nom de la pièce ; `compact` (60 %,
  demi-transparent) et `showOverlays` pour l'écran Pastilles ; marques en cadre fin à la couleur (jamais d'aplat)
  avec leur numéro.
- Zoom (lot 3) : `ZoomableView` / `ZoomScope.of(context)` (`core/widgets/zoom_scope.dart`). Poses et autres
  repères dessinés à `scale / zoom` (taille fixe à l'écran, ancre sur la page) ; cadres des marques à l'échelle de
  la page. Les notes (`NotesLayer`, `manual/notes.dart`) couvrent la page entière (traits enregistrés dans le calque
  de la page, quelle que soit la zone) ; avec `notes` (`NotesInput`), le stylet écrit, `onTapPage` et les repères
  ne réagissent plus.
- Renvois d'étape (lot 7) : `links` (`StepLinkLook` : renvoi, « ↩ 8 », à vérifier) ; cadre à l'encre à l'échelle
  de la page (`_LinkFrame`), « ↩ 8 » de taille fixe au coin haut droit (`_LinkBadge`, couche à `1 / zoom`), sinon
  dessous ou à gauche, toujours dans la zone de l'étape (`linkBadgeOrigin` : un renvoi imprimé à cheval sur le bord
  de la zone, Shelby étape 6, avait son repère coupé) ;
  `highlightedMarkId` / `highlightedLinkId` en orange pendant un déplacement.

Saisie guidée (7d-2) :
- `placement_screen.dart` (lot 16) : garde l'étape et la page montrées, l'outil choisi (`_toolOf`), la barre, la ligne
  d'aide et « Étape vérifiée » ; implémente `PlacementHost`. Un fichier par outil, chacun un `PlacementTool`
  (`placement_tool.dart` : `label`, `hint`, `panel`, `tapPage`, `movingHint` / `moveTo` / `cancelMove`,
  `clearTyped`) avec son propre état : `paint_tool.dart` (`PaintTool`, `tapMark`), `part_tool.dart` (`PartTool`,
  `edit`, `tapOtherReference`), `step_ref_tool.dart` (`StepRefTool`, `tapLink`, `removeLink`), `decal_tool.dart`
  (`DecalTool`), `notes_tool.dart` (`NotesTool`, `bar`). `step_view.dart` : `StepView`, ce que l'écran montre de
  l'étape. `step_contents.dart` : `StepContents` (liste) et `StepSummary`. Nouvel outil : une classe, plus une ligne dans
  `_tools` et dans les onglets. Testé par `test/placement_screen_test.dart` (tous les outils, police Inter chargée).
- Outils « Peinture | Pièce | Étape | Décal | Notes » (`FilterTabs`), interrupteurs « Pastilles » et
  « Mes notes » (`LabeledSwitch`) ; avec Notes, `NotesToolbar` en haut à gauche de la page et le panneau garde les
  couleurs de la notice. Liste de l'étape, « Étape vérifiée » passe à la suivante,
  « Reprendre l'étape », bouton « Pièces » vers l'onglet. « Toute l'étape après montage » sous le titre de la
  liste (le panneau fait 300 px : pas sur la ligne du titre) ; marque touchée → « Peindre après montage… ».
  Outil Étape (lot 7) : numéro tapé sur `PartKeypad` (sans grappes, `placeholder`, `hint` « étapes 1 à N »,
  `enabled`), `stepLinkRefusal` puis `StepLinkRepository.addLink` (`steps/step_links.dart`) ; renvoi touché →
  Déplacer / Agrandir / Réduire / Retirer ; marque de couleur touchée → aussi « Déplacer le repère »
  (un seul déplacement à la fois : `stopMoving`). Panneau : `_LinkRow` par renvoi, `_SubassemblyBox`.
  Pas encore passé au style « Nuancier ».
- `part_keypad.dart` (`PartKeypad.applyKey`) ; `colour_selector_dialog.dart` (`showColourSelector` →
  `ColoursChosen(swatchIds, paintAfter)` ou `PlacedActionChosen` ; lignes « Quand peindre » sous la grille,
  `steps` = étape en cours puis suivantes) ; `part_picker_dialog.dart` (grappes puis grille des pièces déclarées,
  ou référence tapée).
- `guided_entry.dart` : `nearSwatches` à moins de `nearDistance` = 8 % de la largeur de page, `marksWithoutPart`,
  `markSizeFor` = taille mesurée dans le tableau des couleurs.

Repères de pièce (7e) :
- `label_box.dart` (`findLabelBox`, Dart pur : caractères autour du point touché, case couleur pleine exclue et
  toucher sur une case → rien), lancé par `PlacementRepository.boxLabel` (isolate) à la pose et au déplacement ;
  les poses d'avant la 22 n'en ont pas (point sur la case couleur).
- Pièce imprimée deux fois dans une étape (A7 gauche et droite) : une seule pose, plus un **autre repère**
  `PlacementLabels` (point + boîte) par impression ; outil Pièce touché loin des repères existants (> 3 % de la
  largeur) → `addLabel`, près → couleurs de la pose.

Décalques (brique 10b) :
- `decal_repository.dart` : `DecalRepository` (`watchSheets`, `watchPlacedDecals` → `PlacedDecal` : pose + numéro +
  planche, `boxSheetOf`, `placeDecal` crée le décalque à sa première pose, `boxMarker` encadre le numéro imprimé par
  `findLabelBoxInImage`, `updateBox`, `setScheme`, `unlink`, `deletePlacement` → `RemovedDecals` avec les repères
  reliés, leur remplaçant et leurs couleurs, `restore` garde les ids ; 10c : `setApplied`, `setDamaged` (remplacé,
  peint, ignoré ou sans suite ; l'ancienne suite est oubliée, remplaçant posé nulle part supprimé ; 10c-2 : couleur `addedForDecal` qui ne sert plus nulle part supprimée, après l'écriture des nouvelles couleurs) ; `PlacedDecal`
  porte `replacedBy`, `swatchIds`, `done`) ; `decalSheetsProvider`, `placedDecalsProvider` ; `normalizeDecalNumber` (texte
  libre sans espace), `sameDecalNumber` (casse ignorée), `compareDecalNumbers` (tri naturel), `sheetLabel` (« Boîte », « Cartograf 48-112 »), `linkCandidates` (pose d'étape de même
  planche et numéro, schéma compatible, pas encore reliée).
- `decal_keypad.dart` : `DecalKeypad` (`applyKey` : chiffres, `L` lettre suivante, `<`, appui long = tout effacer ;
  touche « Clavier » ou toucher l'affichage → `onKeyboard`, saisie libre `_DecalNumberDialog` dans l'écran)
  et `DecalDiamond` (losange encre, grisé si relié).
- `watchPlacedDecals` passe par `watchTables` (lot 14 : aucune modification manquée) ; `restore`
  ne remet pas deux fois les couleurs d'une pose déjà revenue.
- Écran : `decal_tool.dart` (`DecalTool` : `tapPage` pose, `_askLink`, `tapDecal`, `markingList`, `rows`,
  `_DecalNumberDialog`, `_DecalRow`) ; les étapes de marquage (`markingStepsProvider`) suivent celles du montage ;
  `_toolOf` force Décal (ou Notes) sur une page de marquage ; `stepNumbers` ne contient que le montage.
  `StepPageView.decals` (`DecalLook`) : cadre à l'échelle de la page, losange de taille fixe au coin
  (`linkBadgeOrigin`), « posé ét. 5 » pour un repère relié.

Mode variante (brique 9 ; données : `variants/CLAUDE.md`) :
- `PlacementScreen(variantId:)` : outils Peinture (`variants/retouch_tool.dart`), Décal et Notes (couche de la
  variante) ; `guided` ouvre sur la première pièce à répartir (`PlacementHost.showStep` change d'étape) ; « Étape
  suivante » / « Terminer » au lieu d'« Étape vérifiée ». Sans `variantId`, toujours l'original, avec un rappel
  (`_ActiveVariantNote`) si une variante est active.
- `StepView` : `colours`, `variantId`, `layableSheets` ; `StepContents.readOnly` ; crayon et « retouchée »
  (`PlacedPart.retouched`) ; `showColourSelector` : `onNewColour`, `retouched`, `PlacedAction.reset`.
- `SwatchLook.number` est un texte (`5a`). `setPainted` passe par `variants/variant_painting.dart` : les ids reçus
  peuvent être négatifs (couleur d'une variante).
- `DecalTool` : « Ne pas poser » / « Poser » ; pose seulement les planches réservées à la variante, sur sa page de
  marquage (`placeDecal(variantId:)`).

# manual/ — notice : pages, annotations, en-tête de maquette

- Calque d'annotations JSON (`annotations.dart`), un par page, points en fractions de la page entière. Depuis le
  lot 4 d'ergonomie, l'épaisseur stockée n'est plus lue : un trait est dessiné à `screenWidthOf(outil)` / zoom
  (stylo 3 px, surligneur 18 px à l'écran), anciens traits compris.
- Notes (lot 4, `notes.dart`) : elles se prennent sur la vue d'étape (onglet Pastilles, outil « Notes », et établi,
  bouton « Notes »). `NotesLayer` (stylet ou souris écrit, doigt zoome, bloque le zoom par `ZoomScope.holdOf`
  pendant un trait, gomme à rayon fixe à l'écran), `NotesToolbar` (barre verticale posée sur la page),
  `NotesEditor` (annulation par page, enregistre à chaque trait par `saveAnnotations`), `NotesInput`.
- Notes par variante (9b) : table `VariantNotes` (un JSON par variante et par page), `saveAnnotations(…, variantId:)`,
  `variantNotesProvider`. `NoteSheet.original` / `.variant` dit sur quelle couche écrit `NotesEditor` (annulation par page
  et par couche) ; l'autre se dessine dessous, atténuée si c'est l'original vu d'une variante.
- Onglet Notice (`manual_screen.dart`) : pages seulement (import, recadrage, duplication, suppression) ; la page
  agrandie (`page_canvas.dart`) zoome et montre les notes en lecture seule. Plus de « Dessiner au doigt ».
- Import : `page_import.dart` (`importPhotos`, `importPdf` rendent les ids des pages ajoutées) ;
  `page_import_flow.dart` (`choosePageSource`, `runPageImport` avec progression), aussi pour la notice de
  marquage d'une planche du commerce (`ManualPages.decalSheetId`, brique 10d-2).
- Photo de biais : `crop_screen.dart`, `page_images.dart` (`findSheetCorners`, `rectifyPage`).
- Pages dans `manual_pages/kit_<id>/` via `PhotoStore`, JPEG, côté max 2400 px. Supprimer ou recadrer une page
  efface ses zones d'étapes.
- `kit_header.dart` : onglets de préparation, barre « Préparer » ou « Prochaine étape » avec « Lancer la maquette ».

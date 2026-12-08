# manual/ — notice : pages, annotations, en-tête de maquette

- Calque d'annotations JSON (`annotations.dart`) ; le stylet dessine, le doigt zoome.
- Photo de biais : `crop_screen.dart`, `page_images.dart` (`findSheetCorners`, `rectifyPage`).
- Pages dans `manual_pages/kit_<id>/` via `PhotoStore`, JPEG, côté max 2400 px. Supprimer ou recadrer une page
  efface ses zones d'étapes.
- `kit_header.dart` : onglets de préparation, barre « Préparer » ou « Prochaine étape » avec « Lancer la maquette ».

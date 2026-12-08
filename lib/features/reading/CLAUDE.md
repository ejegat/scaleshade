# reading/ — lecture automatique (7a, 7b)

- Analyse d'image en Dart pur dans un isolate (`page_analysis.dart`), lecture ML Kit sur une planche
  (`marker_reader.dart`).
- Résultats par page dans `PageReadings` (JSON fusionné par `savePageReading`, `page_reading_store.dart` : étapes ;
  d'anciennes clés `codeMarks`, `planParts` restent sans lecteur, sauf `codeMarks`/`partLabels` encore repris par
  les propositions de l'écran Repères).
- Une zone ou une ligne proposée est « à vérifier » et devient celle d'Eric dès qu'il la touche ; une lecture ne
  remplace pas ce qu'Eric a fait.
- Étapes : `step_detection.dart` (cases noires, Platz) ; `framed_steps.dart` (Revell : cadres = grandes zones de
  papier, numéro détouré rempli puis lu, numéro manquant déduit des voisins, doublon final mis de côté).
- Tableau : `colour_table.dart` (Platz, Tamiya), `flag_table.dart` (Revell : couleur = lettre dans un drapeau ;
  tableau lettre → code = dernier nombre de la 1re ligne du bloc) ; `ColourTableRows.label` = repère imprimé,
  `code` = code catalogue ; `ColourCodeProfile.forKit` (marque inconnue = format demandé). Les petites cases sont
  agrandies avec seuil propre avant ML Kit.
- La pose automatique des couleurs près des pièces est abandonnée : ne pas la réintroduire.

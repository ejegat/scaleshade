# parts/ — déclaration des pièces (7c)

- `PartsRepository` : `addSprue` crée les pièces 1 à N par grappe, `updateSprue` en ajoute ou retire celles sans
  couleur, `deleteSprue` supprime ses pièces et leurs poses, `setPlainCount`, `setNumbering`, `addPart`,
  `setUnused`, `deletePart`, `ensurePart` (pièce tapée à la pose) ; `spruesProvider`, `partsProvider`.
- `parts_screen.dart` (onglet Pièces) : par grappe ou numéro simple (`Kits.partNumbering`).
- Nom affiché stocké dans `Parts.reference`, unique par maquette, recalculé par `core/database/parts_upkeep.dart`
  (`partLabel`, `relabelParts`, `fillSprueParts`, `isLetterSprue`) ; en numéro simple, deux pièces de même numéro
  gardent leur nom de grappe.
- Grappes : `Sprues.name` = lettre imprimée (`isLetterSprue`, pièces `B12`) ou nom libre (« Roues 3 »).

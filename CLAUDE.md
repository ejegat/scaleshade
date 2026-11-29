# ScaleShade — contexte projet pour Claude Code

ScaleShade est une appli Flutter de suivi de maquettes pour Eric : notice annotée, plan de peinture par étape,
stock de peintures et correspondances de teintes entre marques. Les specs fonctionnelles complètes sont dans
`docs/specs.md`, et les écrans validés (charte, contenu, enchaînements) dans `docs/screens.md`, avec le
balisage des maquettes dans `docs/screens/`. À lire avant toute fonctionnalité ou écran.

## Sources de référence (hors dépôt, à ouvrir par Eric)

- Doc de specs (Claude Docs) : https://claude.ai/artifact/V2iVy5PWY6XBRANjVxypgG
- Maquettes des écrans (canvas Design, 14 écrans tablette paysage + 1 téléphone) :
  https://claude.ai/artifact/RBaZzHFuAkn8PK4M6uu3Dt
- `docs/specs.md` est une copie de travail des specs au 29/11/2026. En cas d'écart, demander à Eric.

## Cible et environnement

- Appareil principal : tablette Android avec stylet, en **paysage**. Le téléphone ne reçoit qu'un fichier
  (PDF ou Markdown) de la liste d'achats.
- Plateformes du projet : Android et Windows (Windows reporté : Visual Studio pas encore installé).
- Identifiant d'appli : `fr.gaelic.scaleshade`.
- SDK : Flutter 3.50.1 / Dart 3.14, installé dans `C:\Users\jegat\Documents\dev\flutter`.
- Éditeur : VS Code uniquement (pas Android Studio, qui ne sert qu'au SDK Android).
- **Fonctionne hors connexion, sans IA ni service en ligne.** Pas de compte, pas de cloud en V1.

## Conventions de code

- Code, identifiants, commentaires et messages de commit **en anglais** (publication Microsoft Store prévue).
  Les textes affichés dans l'interface sont en français.
- Formatage : `dart format .` ; analyse : `flutter analyze` sans avertissement avant de rendre la main.
- Garder les dépendances au minimum et justifier chaque nouveau package.
- Eric débute en Flutter : expliquer les choix importants en français, simplement, et avancer par petites
  briques testables sur la tablette.

## Modèle de données V0 (noms de code proposés)

| Objet (FR) | Classe | Contenu principal | Liens |
| --- | --- | --- | --- |
| Marque | `Brand` | nom | → peintures |
| Peinture (catalogue) | `Paint` | gamme, code, nom, teinte (couleur) | une marque |
| Correspondance | `PaintMatch` | confiance (exacte / proche / approchante), source (fabricant / communauté / perso) | deux peintures |
| Stock | `StockItem` | nb de pots, nb ouverts, couleur habituelle | une peinture |
| Ligne d'achat | `ShoppingItem` | nb de pots, origine (bilan / racheter / manuel) | une peinture |
| Maquette | `Kit` | nom, marque, référence, échelle, statut, code-barres | pages, étapes, pièces, pastilles |
| Page de notice | `ManualPage` | numéro, image, calque d'annotations | une maquette |
| Étape | `BuildStep` | numéro, terminée, zone(s) sur la ou les pages | une maquette, 1 à 2 pages |
| Pièce | `Part` | référence (ex. B12), grappe | une maquette |
| Pastille | `PaletteSwatch` | numéro, code de la notice, schéma | une maquette, une peinture |
| Pose | `Placement` | position sur la page, **peinte oui/non** | une étape, une pièce, une pastille |

Règles clés :
- Catalogue séparé du stock (l'appli connaît des peintures non possédées, pour proposer des équivalents).
- Le stock compte les pots par référence, pas de fiche par pot.
- « Peinte » est porté par chaque pose (couleur par couleur) ; une pièce est peinte quand toutes ses poses le sont.
- Alertes, vue par couleur, tableau des pièces peintes et bilan sont **calculés** à partir des poses et du stock.

## Décisions déjà prises (ne pas rediscuter sans Eric)

- Marques prioritaires : Vallejo, Tamiya, Humbrol ; ajout d'autres marques possible.
- Correspondances : tables des fabricants + tableaux de la communauté, **sans** références pivot (FS/RAL/RLM).
  Les exemples d'équivalences cités dans les specs et maquettes sont illustratifs, non vérifiés.
- Lecture automatique de la notice dès la V1 (tableau des couleurs, codes près des pièces, multilingue dont
  japonais), sur l'appareil, toujours corrigeable à la main.
- Découpage des étapes : proposé à partir des numéros d'étape repérés, corrigé à la main au stylet. Pas d'IA.
- Alerte « pièce non peinte » **en arrivant sur une étape**, pas en la validant ; choix « elle est peinte » ou « à peindre ».
- Entrée en stock : un écran par ajout, boutons « Suivant » et « Terminé ». Ouverture d'un pot toujours manuelle.
- « Racheter ? » quand le stock tombe à 0 et qu'une maquette en cours en a besoin, ou quand on ouvre le dernier
  pot neuf d'une couleur habituelle. Rien sinon.
- Liste d'achats envoyée par le menu de partage Android (PDF/Markdown) avec les équivalents écrits sous chaque
  ligne ; bouton « Je ne trouve pas » sur la tablette pour les achats en ligne.

## Pas encore décidé

- Base de données locale (piste : SQLite via `drift`), gestion d'état, moteur de reconnaissance de texte.
- Source et format d'import de la base de correspondances.
- Ordre de développement de la V1 (piste : catalogue + stock → fiche maquette → import notice → palette/bilan →
  pastilles et étapes → achats).

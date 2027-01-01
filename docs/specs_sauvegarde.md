# ScaleShade — Lot 18 : sauvegarde et restauration

01/01/2027 · statut : **validée par Eric le 01/01/2027 ; 18a livrée, 18b et 18c à faire**. Rédigée après lecture du code (commit
`4aa7ceb`, build 34, base en version 40). Original dans le projet claude.ai (`specs/SPEC_sauvegarde.md`) ; copie de
travail dans le dépôt : `docs/specs_sauvegarde.md`.

## 1. But

Pouvoir mettre **toutes** les données de l'appli dans un seul fichier, le ranger hors de la tablette, et tout retrouver
à partir de ce fichier : tablette cassée ou changée, appli désinstallée, erreur de manipulation, changement de clé de
signature (§10).

Aujourd'hui la seule copie se fait depuis le PC, et la procédure notée dans `CLAUDE.md` ne prend que
`scaleshade.sqlite`. **Les images des notices et les photos de boîtes ne sont pas dans cette copie.**

## 2. Constat dans le code

- Tout est dans le dossier privé de l'appli (`app_flutter`) : la base `scaleshade.sqlite` et les images.
- Deux colonnes seulement désignent des fichiers : `Kits.photoPath` et `ManualPages.imagePath`. Leurs chemins sont
  **relatifs** à ce dossier (`PhotoStore`) : rien à réécrire à la restauration.
- Notes, lectures de pages, variantes, décalques, suggestions refusées : tout est dans la base.
- `archive`, `share_plus`, `file_picker` et `path_provider` sont déjà là. L'export d'apprentissage écrit déjà un `.zip`
  d'images dans un isolate (`training_export.dart`) : même méthode à reprendre.
- Les migrations partent de n'importe quelle ancienne version : une vieille sauvegarde peut être mise à jour.

## 3. Décisions (Eric, 01/01/2027)

- **Tout ou rien** : on sauvegarde et on restaure l'ensemble. Pas de restauration d'une seule maquette, pas de fusion
  avec les données présentes.
- **Un fichier `.zip` ordinaire**, lisible sur un PC : `scaleshade_sauvegarde_2027-01-01_1252.zip`.
- **Hors ligne** : l'appli écrit un fichier ; Eric choisit où il va (dossier de la tablette, Drive, mail…).
- **Jamais de restauration sans filet** : l'état présent est gardé jusqu'à ce qu'Eric confirme.
- **Aucune nouvelle dépendance** prévue.
- **Entrée « Sauvegarde »** en bas du rail, avec Apprentissage.
- **Rappel au bout de 30 jours**, discret.
- **Premier essai de restauration** sur une version de test installée à côté de la vraie appli (§9).
- **Sauvegarde automatique d'Android désactivée**, une fois la 18b validée (§9).

## 4. Contenu du fichier

```text
manifest.json          format, version de l'appli et de la base, date, nombres, liste des fichiers et tailles
scaleshade.sqlite      copie propre de la base
files/<chemin relatif> images citées par la base, mêmes chemins
```

- `manifest.json` : `format` (1), `appBuild`, `schemaVersion`, `createdAt`, `counts` (maquettes, pages de notice, pots),
  `files` (chemin, taille), `missing` (images citées mais introuvables).
- Seules les images **citées par la base** sont prises : les fichiers orphelins restent dehors.
- Images sans recompression (ce sont des JPEG), base compressée.
- Le catalogue et les futures tables (codes-barres…) suivent d'office, puisqu'ils sont dans la base.

## 5. Sauvegarder (18a)

1. Vérifier la place libre si c'est possible simplement ; sinon, traiter proprement l'erreur d'écriture.
2. Copier la base avec `VACUUM INTO` vers un fichier temporaire. **Ne pas copier `scaleshade.sqlite` à chaud** : des
   écritures récentes peuvent se trouver dans un fichier `-wal` à côté.
3. Lire la liste des images **dans cette copie**, pas dans la base ouverte.
4. Écrire le `.zip` dans un isolate, sous un nom provisoire, puis le renommer une fois complet.
5. **Relire le fichier** : manifeste lisible, tous les fichiers présents, bonnes tailles, `PRAGMA integrity_check` sur
   la base. Sans cela, l'appli n'affiche pas « Sauvegarde prête ».
6. Proposer **« Enregistrer sur la tablette »** (choix du dossier) et **« Partager »** (menu Android).
7. Supprimer les fichiers temporaires, au plus tard à la sauvegarde suivante.

Pendant la sauvegarde, un écran de progression empêche de modifier les données (« Image 34 sur 210 »), avec « Annuler ».

Une image introuvable n'arrête pas la sauvegarde : « Sauvegarde faite, 2 images introuvables », avec les maquettes
concernées.

**À vérifier avant de coder** : sur Android, l'enregistrement de `file_picker` peut demander tout le fichier en mémoire,
ce qui est risqué avec des centaines d'images. Mesurer d'abord la taille réelle des données d'Eric. Si c'est un
problème, écrire par morceaux avec le sélecteur de documents d'Android (un peu de Kotlin, sans dépendance). Même
précaution à la lecture : ouvrir le `.zip` depuis un chemin ou un flux, jamais avec `readAsBytes()`.

## 6. Restaurer (18b)

### 6.1 Choisir et contrôler

Eric choisit un fichier. **Rien n'est modifié** tant que ces contrôles ne sont pas passés :

| Contrôle | Message en cas d'échec |
| --- | --- |
| `.zip` lisible avec un `manifest.json` ScaleShade | « Ce fichier n'est pas une sauvegarde ScaleShade. » |
| `format` connu et `schemaVersion` ≤ celle de l'appli | « Sauvegarde faite avec une version plus récente : mettez d'abord l'appli à jour. » |
| Fichiers présents, tailles et CRC justes, `integrity_check` correct | « Sauvegarde abîmée : rien n'a été changé. » |
| Chemins limités à `files/`, sans `..` ni chemin absolu | même message |
| Place suffisante pour extraire | « Il manque environ 300 Mo. » |

### 6.2 Confirmer

Un dialogue compare les deux états : date, build, nombre de maquettes, de pages et de pots, « Sur la tablette » à gauche,
« Dans la sauvegarde » à droite. Bouton : « Remplacer les données de la tablette ».
Si l'appli ne contient aucune maquette ni aucun pot (première installation), la comparaison est sautée.

### 6.3 Remplacer sans risque

1. Extraire dans un dossier d'attente, **à côté** des données, dans le même stockage.
2. Ouvrir la base extraite et la mettre à jour si elle est plus ancienne. Un échec s'arrête ici, sans rien toucher.
3. Écrire un petit fichier témoin, fermer la base, déplacer les données actuelles dans `before_restore/`, mettre les
   nouvelles à leur place (base, `-wal` et `-shm` compris), effacer le témoin.
4. Relancer l'interface sur la nouvelle base : recréer le `ProviderScope` et vider le cache d'images (un même chemin peut
   désigner une autre image).

**Coupure au milieu** : au démarrage, avant d'ouvrir la base, l'appli cherche le témoin. S'il est là, elle remet
`before_restore/` en place et prévient : « La restauration n'a pas abouti, vos données d'avant sont revenues. »

### 6.4 Revenir en arrière

L'écran Sauvegarde affiche « Restauré le 01/01 à 14:10 » avec **« Revenir aux données d'avant »** et **« Tout est bon,
libérer la place »**. Un seul état d'avant est gardé. Une nouvelle restauration le remplace, après avertissement.

## 7. Ne pas oublier de sauvegarder (18c)

- **Rappel discret** : point sur l'entrée « Sauvegarde » du rail si la dernière sauvegarde a plus de 30 jours, ou s'il
  n'y en a jamais eu. Pas de notification Android ni de dialogue.
- La date retenue est celle où le fichier a été **enregistré ou partagé**, pas celle de sa création. L'appli ne peut pas
  savoir si un fichier partagé est bien arrivé : elle écrit « partagée le… ».
- **Copie avant migration** : quand un nouveau build change la version de la base, garder d'abord une copie interne de la
  base seule (une migration ne touche pas aux images). Les deux dernières sont gardées. Elles protègent d'une migration
  ratée, **pas** d'une désinstallation.

## 8. Écran

Nouvelle entrée **« Sauvegarde »** en bas du rail, avec Apprentissage. Style « Nuancier », paysage.

- **À gauche, « Sauvegarder »** : dernière sauvegarde (« il y a 12 jours, partagée »), contenu (« 14 maquettes, 210
  pages, 186 pots, environ 240 Mo »), bouton principal **« Sauvegarder »**. Rappel : « Gardez ce fichier ailleurs que sur
  la tablette. »
- **À droite, « Restaurer »** : « Choisir une sauvegarde… » en action secondaire, puis l'état du §6.4 s'il existe.
  Cette partie n'apparaît qu'avec la 18b.
- Une seule action principale dans l'écran. Cibles de 44 px au moins, lisible avec un texte agrandi à 1,3.
- Vérifier que le rail tient toujours en 1280 × 800 avec une entrée de plus.

## 9. Découpage et tests

Une session Claude Code par partie, validée avant la suivante.

- [x] **18a** : sauvegarder, avec l'écran et la relecture du fichier. Validée sur la tablette le 01/01/2027
      (build 35). Précisions : CRC contrôlés en plus des tailles ; date de la dernière sauvegarde (§7) écrite dès la 18a ;
      enregistrement par morceaux en Kotlin (`file_picker` charge tout en mémoire ; 62 Mo de données ce jour-là).
- [ ] **18b** : restaurer, reprise après coupure, retour en arrière. Codée le 01/01/2027 (build 36), à essayer dans la
      version de test. Précisions : le témoin (`restore_journal.json`) note aussi ce qui existait avant ; « Revenir aux
      données d'avant » est confirmé (tout ce qui a été saisi depuis est perdu) et protégé des coupures de la même
      façon ; seuls `manual_pages` et `kit_photos` sont acceptés dans `files/` ; un fichier tronqué n'a plus de liste
      lisible, d'où « …, ou il est incomplet ». Une fois validée, désactiver la sauvegarde
      automatique d'Android dans le manifeste : elle est active par défaut, avec une taille limitée, et peut envoyer des
      données chez Google ou en remettre d'anciennes après une réinstallation.
- [ ] **18c** : rappel et copie avant migration.

Le code de sauvegarde et de restauration va dans `lib/features/backup/`, hors des widgets. Aucune migration prévue :
les dates (§7) se rangent dans un petit fichier à part, pour ne pas être écrasées par une restauration.

**Tests automatiques**
- Aller-retour : base remplie (variantes, décalques, notes, photos) → sauvegarde → restauration dans un dossier vide →
  mêmes lignes dans toutes les tables, mêmes images.
- `VACUUM INTO` garde la version de la base (`user_version`) et les écritures qui viennent d'être faites.
- Sauvegarde d'une version plus ancienne : migrée. Plus récente : refusée.
- `.zip` tronqué, sans manifeste, avec image manquante, avec chemin `../` : refusé, données intactes.
- Coupure simulée après chaque étape du §6.3 : on retrouve soit l'ancien état complet, soit le nouveau, jamais un mélange.
- Disque plein pendant la sauvegarde et pendant l'extraction.

**Critères d'acceptation sur la tablette**
- Le fichier s'ouvre sur le PC et contient les images des notices.
- Après restauration, une maquette en cours montre les mêmes cases cochées, notes, décalques et variantes.
- « Revenir aux données d'avant » rend l'état exact d'avant.
- Tout fonctionne en mode avion, en enregistrant sur la tablette.

**Précaution** : la première restauration ne se fait pas sur les données d'Eric, mais dans une **version de test
installée à côté** (autre identifiant d'application, autre nom sous l'icône). Avant le premier essai sur la vraie appli,
faire une copie complète par `adb`, images comprises.

## 10. Après le lot : changer la clé de signature

Hors du lot, mais c'est lui qui le rend possible. Ordre à respecter :
1. sauvegarde faite par l'appli, copiée sur le PC ;
2. copie complète par `adb` en plus ;
3. **restauration de ce fichier réussie dans la version de test** ;
4. seulement ensuite : désinstaller, installer l'appli signée avec la nouvelle clé, restaurer.

La nouvelle clé doit elle aussi être gardée en deux endroits, hors du dépôt.

## 11. Hors du lot

- Restaurer ou partager une seule maquette ; fusionner deux sauvegardes ; synchroniser deux tablettes.
- Envoi automatique vers un cloud ; chiffrement ou mot de passe du fichier.
- Le changement de clé lui-même (§10).

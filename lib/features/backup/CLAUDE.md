# backup/ — sauvegarde et restauration de toutes les données (lots 18a et 18b ; spec : `docs/specs_sauvegarde.md`)

- `backup_service.dart` (`createBackup`) : `VACUUM INTO` vers une copie, liste des images lue **dans la copie**, `.zip`
  écrit puis relu dans un isolate sous un nom `.partial`, renommé à la fin. Le dossier `<cache>/backup/` appartient aux
  sauvegardes : vidé au début, après une erreur et après « Annuler ».
- `backup_zip.dart` : `writeBackupZip` (images sans compression) et `readBackupZip` (présence, tailles, CRC, chemins,
  `integrity_check`, version de la base ; extrait les images si `imagesRoot`), pour les deux sens. `backup_manifest.dart` : `manifest.json`.
- `backup_database.dart` : `readDatabaseFile` ouvre une base à part, sans migration. `citedImagesSql` : **une nouvelle
  colonne qui désigne un fichier doit y être ajoutée**, sinon ses images manquent à la sauvegarde ; un nouveau dossier d'images : `imageFolders` (`backup_manifest.dart`).
- `backup_log.dart` : date du dernier enregistrement ou partage, `backup_log.json` à côté de la base, jamais dans le
  `.zip`.
- `backup_device.dart` : canal `fr.gaelic.scaleshade/backup` (`freeBytes`, `save`) servi par `MainActivity.kt`, qui copie
  par morceaux ; `file_picker` chargerait tout en mémoire. Pas encore de version Windows.
- `backup_controller.dart` : états `BackupIdle` / `BackupRunning` / `BackupReady` / `BackupFailed`.
- `backup_isolate.dart` (`runBackupWork`) : travail dans un isolate avec progression et annulation ; la fonction envoyée
  est de premier niveau.
- `restore_service.dart` : `inspectBackup` (contrôle seul), `stageBackup` (extrait dans `restore_staging/`, migre la base).
- `data_swap.dart` : échange par déplacements (`swapInRestored`, `swapBackBefore`, `forgetBefore`), témoin
  `restore_journal.json`, `recoverData` au démarrage. Toute étape ajoutée passe par `onStep` : les tests coupent à chacune.
- `data_host.dart` (`DataHost`, racine de l'appli) : possède le `ProviderScope` ; `replace` retire les écrans, ferme la
  base, échange, vide le cache d'images et relance tout. `startMessageProvider` : message montré par `HomeShell`.
- Tests : `test/restore_test.dart`, `test/restore_screen_test.dart`, `test/backup_test.dart` (vrais fichiers, disque plein par `/dev/full`), `test/backup_screen_test.dart`.

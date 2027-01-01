# backup/ — sauvegarde de toutes les données (lot 18a ; spec : `docs/specs_sauvegarde.md`)

- `backup_service.dart` (`createBackup`) : `VACUUM INTO` vers une copie, liste des images lue **dans la copie**, `.zip`
  écrit puis relu dans un isolate sous un nom `.partial`, renommé à la fin. Le dossier `<cache>/backup/` appartient aux
  sauvegardes : vidé au début, après une erreur et après « Annuler ».
- `backup_zip.dart` : `writeBackupZip` (images sans compression) et `checkBackupZip` (présence, tailles, CRC,
  `integrity_check`, version de la base), à réutiliser pour la 18b. `backup_manifest.dart` : `manifest.json`.
- `backup_database.dart` : `readDatabaseFile` ouvre une base à part, sans migration. `citedImagesSql` : **une nouvelle
  colonne qui désigne un fichier doit y être ajoutée**, sinon ses images manquent à la sauvegarde.
- `backup_log.dart` : date du dernier enregistrement ou partage, `backup_log.json` à côté de la base, jamais dans le
  `.zip`.
- `backup_device.dart` : canal `fr.gaelic.scaleshade/backup` (`freeBytes`, `save`) servi par `MainActivity.kt`, qui copie
  par morceaux ; `file_picker` chargerait tout en mémoire. Pas encore de version Windows.
- `backup_controller.dart` : états `BackupIdle` / `BackupRunning` / `BackupReady` / `BackupFailed`.
- Tests : `test/backup_test.dart` (vrais fichiers, disque plein par `/dev/full`), `test/backup_screen_test.dart`.

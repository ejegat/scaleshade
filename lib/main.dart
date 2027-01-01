import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import 'package:path_provider/path_provider.dart';

import 'features/backup/data_host.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  // The tablet is used in landscape only (docs/screens.md).
  await SystemChrome.setPreferredOrientations([
    DeviceOrientation.landscapeLeft,
    DeviceOrientation.landscapeRight,
  ]);
  // The same folder as the database and the PhotoStore.
  runApp(DataHost(root: await getApplicationDocumentsDirectory()));
}

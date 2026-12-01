import 'package:material_ui/material_ui.dart';

import 'core/navigation/home_shell.dart';
import 'core/theme/app_theme.dart';

class ScaleShadeApp extends StatelessWidget {
  const ScaleShadeApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'ScaleShade',
      debugShowCheckedModeBanner: false,
      theme: buildAppTheme(),
      home: const HomeShell(),
    );
  }
}

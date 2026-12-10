/// Version shown at the bottom of the navigation rail, so that Eric can say
/// which build a test note is about (ergonomics lot 2).
///
/// [appBuild] goes up by 1 with every lot delivered on the tablet; keep
/// `version:` in pubspec.yaml in step (`1.0.0+<appBuild>`).
library;

const appVersion = '1.0.0';
const appBuild = 15;

/// When the app was built, passed at launch:
/// `--dart-define=BUILD_DATE="$(Get-Date -Format 'dd/MM HH:mm')"` with
/// `flutter run` (PowerShell), or through the VS Code launch configuration
/// (`.vscode/launch.json`, task "build date"). "dev" when not given.
const buildDate = String.fromEnvironment('BUILD_DATE', defaultValue: 'dev');

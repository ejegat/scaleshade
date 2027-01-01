import 'dart:io';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../app.dart';
import '../../core/database/app_database.dart';
import '../../core/theme/app_theme.dart';
import 'backup_errors.dart';
import 'data_swap.dart';

/// Replaces the data under the running app.
abstract interface class DataReplacer {
  /// Takes the screens away, closes [db], runs [swap] on the app's private
  /// folder, then starts the screens again on what is there, with [done] as
  /// a message. A swap that fails is undone.
  Future<void> replace({
    required AppDatabase db,
    required void Function(Directory root) swap,
    required String done,
  });
}

final dataReplacerProvider = Provider<DataReplacer>(
  (ref) => throw UnimplementedError('provided by DataHost'),
);

/// What to tell Eric when the screens start: a restore just made, or one
/// that did not finish. Null most of the time.
final startMessageProvider = Provider<String?>((ref) => null);

/// What an interrupted swap gives at the next start.
String recoveredText(SwapKind kind) => switch (kind) {
  SwapKind.restore =>
    'La restauration n’a pas abouti, vos données d’avant sont revenues.',
  SwapKind.undo =>
    'Le retour aux données d’avant n’a pas abouti : rien n’a été changé.',
};

/// Root of the app: owns the `ProviderScope`, so that a restore can start
/// everything again on the new database (docs/specs_sauvegarde.md §6.3).
///
/// It first puts an interrupted swap right, before anything opens the
/// database. If that fails, the app does not start: opening would create an
/// empty database beside the real one.
class DataHost extends StatefulWidget {
  const DataHost({
    super.key,
    required this.root,
    this.child = const ScaleShadeApp(),
  });

  final Directory root;

  /// Replaced in the tests.
  final Widget child;

  @override
  State<DataHost> createState() => _DataHostState();
}

enum _Phase { running, replacing, blocked }

class _DataHostState extends State<DataHost> implements DataReplacer {
  var _phase = _Phase.running;
  var _generation = 0;
  String? _message;

  @override
  void initState() {
    super.initState();
    _message = _recover();
  }

  /// Returns what to tell Eric; blocks the app on a failure.
  String? _recover() {
    try {
      final undone = recoverData(widget.root);
      return undone == null ? null : recoveredText(undone);
    } catch (e) {
      debugPrint('recovery failed: $e');
      _phase = _Phase.blocked;
      return null;
    }
  }

  @override
  Future<void> replace({
    required AppDatabase db,
    required void Function(Directory root) swap,
    required String done,
  }) async {
    setState(() => _phase = _Phase.replacing);
    // The screens are gone once the frame is drawn: nothing reads any more.
    await WidgetsBinding.instance.endOfFrame;
    var message = done;
    var phase = _Phase.running;
    try {
      await db.close();
      swap(widget.root);
    } catch (e) {
      message = restoreErrorText(e);
      try {
        recoverData(widget.root);
      } catch (e) {
        debugPrint('recovery failed: $e');
        phase = _Phase.blocked;
      }
    }
    // The same path may now be another picture.
    PaintingBinding.instance.imageCache
      ..clear()
      ..clearLiveImages();
    if (!mounted) return;
    setState(() {
      _phase = phase;
      _message = message;
      _generation++;
    });
  }

  @override
  Widget build(BuildContext context) => switch (_phase) {
    _Phase.running => ProviderScope(
      key: ValueKey(_generation),
      overrides: [
        dataReplacerProvider.overrideWithValue(this),
        startMessageProvider.overrideWithValue(_message),
      ],
      child: widget.child,
    ),
    _Phase.replacing => const _Notice(text: 'Remplacement des données…'),
    _Phase.blocked => _Notice(
      text:
          'Une restauration interrompue n’a pas pu être annulée. Vos données '
          'd’avant sont toujours sur la tablette : n’effacez pas l’appli.\n\n'
          'Libérez de la place si la tablette est pleine, puis réessayez.',
      action: () => setState(() {
        _phase = _Phase.running;
        _message = _recover();
      }),
    ),
  };
}

/// A whole page with a few words, without the database.
class _Notice extends StatelessWidget {
  const _Notice({required this.text, this.action});

  final String text;
  final VoidCallback? action;

  @override
  Widget build(BuildContext context) => MaterialApp(
    debugShowCheckedModeBanner: false,
    theme: buildAppTheme(),
    home: Scaffold(
      body: Center(
        child: SizedBox(
          width: 520,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(text, textAlign: TextAlign.center),
              if (action case final action?) ...[
                const SizedBox(height: 24),
                FilledButton(onPressed: action, child: const Text('Réessayer')),
              ],
            ],
          ),
        ),
      ),
    ),
  );
}

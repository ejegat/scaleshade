/// "Pot ouvert" and "Pot terminé" from a palette colour at the workbench:
/// they set the state of the paint's pot in the stock (no pot count since
/// 2026-12-06). An empty pot a kit still needs goes on the shopping list
/// by itself (brick 8).
library;

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../catalog/catalog_repository.dart';
import '../stock/stock_repository.dart';

/// Declares that the pot of [paint] is open.
Future<void> openPot(
  BuildContext context,
  WidgetRef ref,
  CatalogEntry paint,
) async {
  if (paint.stock?.state == PotState.opened) {
    _snack(context, 'Le pot de ${paint.label} est déjà ouvert.');
    return;
  }
  await ref
      .read(stockRepositoryProvider)
      .setPaintState(paint.paint.id, PotState.opened);
  if (context.mounted) _snack(context, 'Pot de ${paint.label} ouvert.');
}

/// Declares that the pot of [paint] is used up: it stays in the stock as
/// "vide".
Future<void> finishPot(
  BuildContext context,
  WidgetRef ref,
  CatalogEntry paint,
) async {
  final repo = ref.read(stockRepositoryProvider);
  await repo.setPaintState(paint.paint.id, PotState.empty);
  final needed = await repo.isNeededByActiveKit(paint.paint.id);
  if (!context.mounted) return;
  _snack(
    context,
    needed
        ? 'Pot de ${paint.label} vide : une maquette en a encore besoin, '
              'il passe dans la liste d’achats.'
        : 'Pot de ${paint.label} vide.',
  );
}

void _snack(BuildContext context, String text) {
  ScaffoldMessenger.of(context)
    ..hideCurrentSnackBar()
    ..showSnackBar(SnackBar(content: Text(text)));
}

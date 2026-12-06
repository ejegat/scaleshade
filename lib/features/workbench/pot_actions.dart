/// "Pot ouvert" and "Pot terminé" from a palette colour at the workbench:
/// they move the paint's pots in the stock (closed → opened, opened → gone).
/// At 0 pot, a paint a kit still needs goes on the shopping list by itself
/// (brick 8).
library;

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../catalog/catalog_repository.dart';
import '../stock/stock_repository.dart';

/// Declares that a pot of [paint] is now open: a closed pot becomes an
/// opened one (or an opened pot is added when none is closed).
Future<void> openPot(
  BuildContext context,
  WidgetRef ref,
  CatalogEntry paint,
) async {
  final result = await ref
      .read(stockRepositoryProvider)
      .openPot(paint.paint.id);
  if (!context.mounted) return;
  _snack(context, switch (result) {
    OpenPotResult.opened => 'Pot de ${paint.label} ouvert.',
    OpenPotResult.added =>
      'Aucun pot fermé de ${paint.label} en stock : '
          'un pot ouvert est ajouté.',
  });
}

/// Declares that a pot of [paint] is used up: one opened pot fewer (a
/// closed one when none is open). At 0 pot the entry stays, "vide".
Future<void> finishPot(
  BuildContext context,
  WidgetRef ref,
  CatalogEntry paint,
) async {
  final repo = ref.read(stockRepositoryProvider);
  final item = await repo.finishPot(paint.paint.id);
  if (!context.mounted) return;
  if (item == null) {
    _snack(context, 'Aucun pot de ${paint.label} en stock.');
    return;
  }
  final left = item.total;
  final needed = left == 0 && await repo.isNeededByActiveKit(paint.paint.id);
  if (!context.mounted) return;
  _snack(
    context,
    left > 0
        ? 'Pot de ${paint.label} terminé : il en reste ${stockText(item)}.'
        : needed
        ? 'Dernier pot de ${paint.label} terminé : une maquette en a '
              'encore besoin, il passe dans la liste d’achats.'
        : 'Dernier pot de ${paint.label} terminé.',
  );
}

void _snack(BuildContext context, String text) {
  ScaffoldMessenger.of(context)
    ..hideCurrentSnackBar()
    ..showSnackBar(SnackBar(content: Text(text)));
}

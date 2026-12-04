/// "Pot ouvert" and "Pot terminé" from a palette colour at the workbench,
/// with the "Racheter ?" prompt of the spec.
library;

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../catalog/catalog_repository.dart';
import '../stock/stock_repository.dart';

/// Declares that a new pot of [paint] is open. Offers "Racheter ?" when it
/// was the last new pot of a usual colour.
Future<void> openPot(
  BuildContext context,
  WidgetRef ref,
  CatalogEntry paint,
) async {
  final stock = paint.stock;
  if (stock == null || stock.openCount >= stock.potCount) {
    _snack(context, 'Tous les pots de ${paint.label} sont déjà ouverts.');
    return;
  }
  final askRestock = await ref
      .read(stockRepositoryProvider)
      .openPot(paint.paint.id);
  if (!context.mounted) return;
  if (askRestock) {
    await _askRestock(
      context,
      ref,
      paint,
      'C’était le dernier pot neuf de cette couleur habituelle.',
    );
  } else {
    _snack(context, 'Pot de ${paint.label} ouvert.');
  }
}

/// Declares that a pot of [paint] is used up. Offers "Racheter ?" when the
/// stock reaches 0 while a kit in progress still needs it.
Future<void> finishPot(
  BuildContext context,
  WidgetRef ref,
  CatalogEntry paint,
) async {
  final stock = paint.stock;
  if (stock == null || stock.potCount == 0) {
    _snack(context, 'Aucun pot de ${paint.label} en stock.');
    return;
  }
  final repo = ref.read(stockRepositoryProvider);
  await repo.finishPot(paint.paint.id);
  final empty = stock.potCount == 1;
  final needed = empty && await repo.isNeededByKitInProgress(paint.paint.id);
  if (!context.mounted) return;
  if (needed) {
    await _askRestock(
      context,
      ref,
      paint,
      'Le stock est à 0 et une maquette en cours en a encore besoin.',
    );
  } else {
    _snack(
      context,
      empty
          ? 'Dernier pot de ${paint.label} terminé.'
          : 'Pot de ${paint.label} terminé.',
    );
  }
}

Future<void> _askRestock(
  BuildContext context,
  WidgetRef ref,
  CatalogEntry paint,
  String reason,
) async {
  final yes = await showDialog<bool>(
    context: context,
    builder: (context) => AlertDialog(
      title: Text('Racheter ${paint.label} ?'),
      content: SizedBox(
        width: 480,
        child: Text('${paint.label} ${paint.paint.name} : $reason'),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context, false),
          child: const Text('Non'),
        ),
        FilledButton(
          onPressed: () => Navigator.pop(context, true),
          child: const Text('Ajouter à la liste d’achats'),
        ),
      ],
    ),
  );
  if (yes != true) return;
  await ref.read(stockRepositoryProvider).addToShoppingList(paint.paint.id);
  if (context.mounted) {
    _snack(context, '${paint.label} ajoutée à la liste d’achats.');
  }
}

void _snack(BuildContext context, String text) {
  ScaffoldMessenger.of(context)
    ..hideCurrentSnackBar()
    ..showSnackBar(SnackBar(content: Text(text)));
}

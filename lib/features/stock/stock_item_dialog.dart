import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/theme/app_colors.dart';
import '../../core/theme/app_theme.dart';
import '../../core/utils/plural.dart';
import '../../core/widgets/color_tile.dart';
import '../../core/widgets/count_stepper.dart';
import '../catalog/catalog_repository.dart';
import 'pot_status.dart';
import 'stock_repository.dart';

/// Actions on one stock line, opened by tapping it on the Stock screen:
/// open a pot, finish a pot, correct the counts, remove from stock.
Future<void> showStockItemDialog(BuildContext context, CatalogEntry entry) {
  return showDialog<void>(
    context: context,
    builder: (_) => _StockItemDialog(entry),
  );
}

/// Asks "Racheter ?" and adds the paint to the shopping list on yes.
Future<void> askRestock(
  BuildContext context,
  WidgetRef ref,
  CatalogEntry entry,
) async {
  final messenger = ScaffoldMessenger.of(context);
  final yes = await showDialog<bool>(
    context: context,
    builder: (context) => AlertDialog(
      title: const Text('Racheter ?'),
      content: Text(
        "C'était le dernier pot neuf de ${entry.label} ${entry.paint.name}, "
        "une couleur habituelle. L'ajouter à la liste d'achats ?",
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context, false),
          child: const Text('Non'),
        ),
        FilledButton(
          onPressed: () => Navigator.pop(context, true),
          child: const Text('Ajouter à la liste'),
        ),
      ],
    ),
  );
  if (yes != true) return;
  await ref.read(stockRepositoryProvider).addToShoppingList(entry.paint.id);
  messenger.showSnackBar(
    SnackBar(content: Text("${entry.label} ajouté à la liste d'achats")),
  );
}

class _StockItemDialog extends ConsumerStatefulWidget {
  const _StockItemDialog(this.entry);

  final CatalogEntry entry;

  @override
  ConsumerState<_StockItemDialog> createState() => _StockItemDialogState();
}

class _StockItemDialogState extends ConsumerState<_StockItemDialog> {
  late int _pots = widget.entry.stock!.potCount;
  late int _open = widget.entry.stock!.openCount;
  late bool _usual = widget.entry.stock!.isUsual;

  CatalogEntry get _entry => widget.entry;
  StockRepository get _repo => ref.read(stockRepositoryProvider);

  void _snack(ScaffoldMessengerState messenger, String text) {
    messenger.showSnackBar(SnackBar(content: Text(text)));
  }

  Future<void> _openPot() async {
    final messenger = ScaffoldMessenger.of(context);
    final shouldAskRestock = await _repo.openPot(_entry.paint.id);
    if (!mounted) return;
    if (shouldAskRestock) {
      await askRestock(context, ref, _entry);
    } else {
      _snack(messenger, 'Pot ouvert : ${_entry.label}');
    }
    if (mounted) Navigator.pop(context);
  }

  Future<void> _finishPot() async {
    final messenger = ScaffoldMessenger.of(context);
    final removed = await _repo.finishPot(_entry.paint.id);
    if (!mounted) return;
    Navigator.pop(context);
    _snack(
      messenger,
      removed
          ? 'Dernier pot terminé : ${_entry.label} sort du stock'
          : 'Pot terminé : ${_entry.label}',
    );
  }

  Future<void> _save() async {
    final messenger = ScaffoldMessenger.of(context);
    final removed = await _repo.edit(
      paintId: _entry.paint.id,
      potCount: _pots,
      openCount: _open,
      isUsual: _usual,
    );
    if (!mounted) return;
    Navigator.pop(context);
    if (removed) _snack(messenger, '${_entry.label} sort du stock (0 pot)');
  }

  Future<void> _remove() async {
    final messenger = ScaffoldMessenger.of(context);
    final yes = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Retirer du stock ?'),
        content: Text(
          '${_entry.label} ${_entry.paint.name} sera retiré du stock. '
          'La référence reste dans le catalogue.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Annuler'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Retirer'),
          ),
        ],
      ),
    );
    if (yes != true || !mounted) return;
    await _repo.remove(_entry.paint.id);
    if (!mounted) return;
    Navigator.pop(context);
    _snack(messenger, '${_entry.label} retiré du stock');
  }

  @override
  Widget build(BuildContext context) {
    final item = _entry.stock!;
    final status = potStatus(item);
    final newPots = item.potCount - item.openCount;
    const labelStyle = TextStyle(fontSize: 14, fontWeight: FontWeight.w500);

    return AlertDialog(
      title: Row(
        children: [
          ColorTile(color: Color(_entry.paint.color), size: 56),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(_entry.label),
                Text(
                  '${_entry.paint.range} · ${_entry.paint.name}',
                  style: const TextStyle(
                    fontFamily: AppFonts.text,
                    fontSize: 14,
                    color: AppColors.textSecondary,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
      content: SizedBox(
        width: 480,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              '${plural(item.potCount, 'pot')} · ${status.text}',
              style: TextStyle(
                color: status.warning
                    ? AppColors.missingText
                    : AppColors.textSecondary,
              ),
            ),
            const SizedBox(height: 16),
            Row(
              children: [
                Expanded(
                  child: OutlinedButton.icon(
                    onPressed: newPots > 0 ? _openPot : null,
                    icon: const Icon(Icons.lock_open_outlined),
                    label: const Text('Pot ouvert'),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: OutlinedButton.icon(
                    onPressed: item.potCount > 0 ? _finishPot : null,
                    icon: const Icon(Icons.delete_sweep_outlined),
                    label: const Text('Pot terminé'),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 24),
            const Divider(),
            const SizedBox(height: 12),
            const Text('Corriger', style: labelStyle),
            const SizedBox(height: 12),
            Row(
              children: [
                const SizedBox(width: 110, child: Text('Pots')),
                CountStepper(
                  value: _pots,
                  decreaseLabel: 'Retirer un pot',
                  increaseLabel: 'Ajouter un pot',
                  onChanged: (v) => setState(() {
                    _pots = v;
                    if (_open > v) _open = v;
                  }),
                ),
              ],
            ),
            const SizedBox(height: 12),
            Row(
              children: [
                const SizedBox(width: 110, child: Text('Dont ouverts')),
                CountStepper(
                  value: _open,
                  max: _pots,
                  decreaseLabel: 'Un ouvert de moins',
                  increaseLabel: 'Un ouvert de plus',
                  onChanged: (v) => setState(() => _open = v),
                ),
              ],
            ),
            const SizedBox(height: 8),
            SwitchListTile(
              contentPadding: EdgeInsets.zero,
              value: _usual,
              onChanged: (v) => setState(() => _usual = v),
              title: const Text('Couleur habituelle'),
              subtitle: const Text("Garder au moins un pot neuf d'avance"),
            ),
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: _remove,
          style: TextButton.styleFrom(foregroundColor: AppColors.missingText),
          child: const Text('Retirer du stock'),
        ),
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('Fermer'),
        ),
        FilledButton(onPressed: _save, child: const Text('Enregistrer')),
      ],
    );
  }
}

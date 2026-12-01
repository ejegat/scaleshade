import 'package:drift/drift.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/database/database_provider.dart';
import '../../core/widgets/section_page.dart';

/// Number of references in stock and total number of pots, updated live.
final stockSummaryProvider = StreamProvider<({int references, int pots})>((
  ref,
) {
  final db = ref.watch(databaseProvider);
  final items = db.stockItems;
  final references = items.id.count();
  final pots = items.potCount.sum();
  final query = db.selectOnly(items)..addColumns([references, pots]);
  return query.watchSingle().map(
    (row) => (references: row.read(references) ?? 0, pots: row.read(pots) ?? 0),
  );
});

/// Paint stock (screen 9, brick 1).
class StockScreen extends ConsumerWidget {
  const StockScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final summary = ref.watch(stockSummaryProvider).value;
    return SectionPage(
      title: 'Stock de peintures',
      subtitle: summary == null
          ? null
          : '${_plural(summary.references, 'référence')} · '
                '${_plural(summary.pots, 'pot')}',
      child: const ComingSoon(
        icon: Icons.format_color_fill_outlined,
        message: 'Vos pots de peinture arriveront ici.',
      ),
    );
  }
}

String _plural(int count, String word) => '$count $word${count > 1 ? 's' : ''}';

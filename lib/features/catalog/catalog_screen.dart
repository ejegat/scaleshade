import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/database/database_provider.dart';
import '../../core/widgets/section_page.dart';

/// Number of brands and paints in the catalogue, updated live.
final catalogSummaryProvider = StreamProvider<({int brands, int paints})>((
  ref,
) {
  final db = ref.watch(databaseProvider);
  return db
      .customSelect(
        'SELECT (SELECT COUNT(*) FROM brands) AS brand_count, '
        '(SELECT COUNT(*) FROM paints) AS paint_count',
        // Re-run the query whenever one of these tables changes.
        readsFrom: {db.brands, db.paints},
      )
      .watchSingle()
      .map(
        (row) => (
          brands: row.read<int>('brand_count'),
          paints: row.read<int>('paint_count'),
        ),
      );
});

/// Paint catalogue of all brands, owned or not (brick 1).
class CatalogScreen extends ConsumerWidget {
  const CatalogScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final summary = ref.watch(catalogSummaryProvider).value;
    return SectionPage(
      title: 'Catalogue',
      subtitle: summary == null
          ? null
          : '${summary.brands} marque${summary.brands > 1 ? 's' : ''} · '
                '${summary.paints} peinture${summary.paints > 1 ? 's' : ''}',
      child: const ComingSoon(
        icon: Icons.palette_outlined,
        message: 'Les nuanciers Vallejo, Tamiya et Humbrol arriveront ici.',
      ),
    );
  }
}

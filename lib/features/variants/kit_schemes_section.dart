/// « Schéma de peinture » of a kit's card (brick 9): the active scheme and
/// the way to the variants.
library;

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/theme/nuancier_style.dart';
import '../../core/utils/plural.dart';
import '../../core/widgets/nuancier_buttons.dart';
import '../palette/scheme.dart';
import 'variant_repository.dart';
import 'variants_screen.dart';

class KitSchemesSection extends ConsumerWidget {
  const KitSchemesSection({super.key, required this.kitId});

  final int kitId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final scheme = ref.watch(resolvedSchemeProvider(kitId));
    final count = ref.watch(variantsProvider(kitId)).value?.length ?? 0;
    final name = switch (scheme?.variant) {
      final variant? => '« ${variant.name} »',
      null when scheme?.scheme != null => 'Original (schéma ${scheme!.scheme})',
      null => 'Original',
    };
    return Column(
      key: const Key('kit-schemes'),
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(
          'Schéma de peinture',
          style: Theme.of(context).textTheme.titleMedium,
        ),
        const SizedBox(height: NuancierMetrics.gapS),
        Row(
          children: [
            Expanded(
              child: Text(
                count == 0 ? name : '$name · ${plural(count, 'variante')}',
              ),
            ),
            UnderlineButton(
              label: 'Schémas et variantes',
              onPressed: () => openVariants(context, kitId),
            ),
          ],
        ),
      ],
    );
  }
}

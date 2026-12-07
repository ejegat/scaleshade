import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/database/app_database.dart';
import '../../core/files/photo_store.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/nuancier_style.dart';
import 'kit_repository.dart';

/// A kit's status as a Nuancier tag: icon and label above a coloured bar
/// (never colour alone), like [StatusTag] for the stock.
class KitStatusChip extends StatelessWidget {
  const KitStatusChip(this.status, {super.key, this.label});

  final KitStatus status;

  /// Text shown instead of the status name.
  final String? label;

  @override
  Widget build(BuildContext context) {
    final (color, icon) = switch (status) {
      KitStatus.inProgress => (AppColors.toCheckText, Icons.construction),
      KitStatus.preparing => (AppColors.closeMatchText, Icons.checklist),
      KitStatus.notStarted => (
        AppColors.textSecondary,
        Icons.inventory_2_outlined,
      ),
      KitStatus.finished => (AppColors.inStockText, Icons.check),
    };
    final text =
        label ??
        (status == KitStatus.notStarted ? 'Stock de boîtes' : status.label);
    return Align(
      alignment: Alignment.centerLeft,
      child: Semantics(
        label: text,
        excludeSemantics: true,
        child: DecoratedBox(
          decoration: BoxDecoration(
            border: Border(
              bottom: BorderSide(
                color: color,
                width: NuancierMetrics.underlineWidth,
              ),
            ),
          ),
          child: Padding(
            padding: const EdgeInsets.only(bottom: NuancierMetrics.gapXs - 1),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(icon, size: 16, color: color),
                const SizedBox(width: NuancierMetrics.gapXs),
                Flexible(
                  child: Text(
                    text,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: Theme.of(context).textTheme.labelMedium
                        ?.copyWith(fontWeight: FontWeight.w500),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// A stored photo (relative path), or a placeholder icon when there is none.
class KitPhoto extends ConsumerWidget {
  const KitPhoto({super.key, required this.path, this.size, this.placeholder});

  final String? path;

  /// Square thumbnail size; null fills the available space.
  final double? size;
  final Widget? placeholder;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final store = ref.watch(photoStoreProvider).value;
    final fallback =
        placeholder ??
        const Icon(Icons.inventory_2_outlined, color: AppColors.border);
    Widget child;
    if (path == null || store == null) {
      child = Center(child: fallback);
    } else {
      final pixelRatio = MediaQuery.devicePixelRatioOf(context);
      child = Image.file(
        store.fileOf(path!),
        fit: BoxFit.cover,
        // Decode thumbnails small to save memory.
        cacheWidth: size == null ? null : (size! * pixelRatio).round(),
        errorBuilder: (_, _, _) => Center(child: fallback),
      );
    }
    return ClipRRect(
      borderRadius: BorderRadius.circular(NuancierMetrics.radius),
      child: Container(
        width: size,
        height: size,
        color: AppColors.background,
        child: child,
      ),
    );
  }
}

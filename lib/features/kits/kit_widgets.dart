import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/database/app_database.dart';
import '../../core/files/photo_store.dart';
import '../../core/theme/app_colors.dart';
import 'kit_repository.dart';

/// Coloured label of a kit's status.
class KitStatusChip extends StatelessWidget {
  const KitStatusChip(this.status, {super.key});

  final KitStatus status;

  @override
  Widget build(BuildContext context) {
    final (background, foreground) = switch (status) {
      KitStatus.inProgress => (AppColors.toCheck, AppColors.toCheckText),
      KitStatus.preparing => (AppColors.closeMatch, AppColors.closeMatchText),
      KitStatus.notStarted => (
        const Color(0xFFE6E3DC),
        const Color(0xFF3A3F44),
      ),
      KitStatus.finished => (AppColors.inStock, AppColors.inStockText),
    };
    return Align(
      alignment: Alignment.centerLeft,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
        decoration: BoxDecoration(
          color: background,
          borderRadius: BorderRadius.circular(14),
        ),
        child: Text(
          status == KitStatus.notStarted ? 'Stock de boîtes' : status.label,
          style: TextStyle(
            fontSize: 13,
            fontWeight: FontWeight.w500,
            color: foreground,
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
      borderRadius: BorderRadius.circular(size == null ? 16 : 8),
      child: Container(
        width: size,
        height: size,
        color: const Color(0xFFEBE8E2),
        child: child,
      ),
    );
  }
}

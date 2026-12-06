import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/database/app_database.dart' show Kit, KitStatus;
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_theme.dart';
import '../kits/kit_form_screen.dart';
import '../kits/kit_repository.dart';
import '../palette/palette_screen.dart';
import '../placements/placement_screen.dart';
import 'manual_screen.dart';

/// Kit name and the preparation steps (Fiche, Notice, Palette, Pastilles).
/// A kit still in the box stash gets a "Préparer la maquette" bar below.
class KitHeader extends StatelessWidget {
  const KitHeader({super.key, required this.kit, required this.current});

  final Kit kit;

  /// Label of the current preparation step, e.g. "2 Notice".
  final String current;

  /// Notice, Palette and Pastilles are tabs of the same kit: opening one closes the
  /// other, so "Retour" always goes back to the kit list.
  void _open(BuildContext context, Widget screen) {
    Navigator.of(context).pushAndRemoveUntil(
      MaterialPageRoute<void>(builder: (_) => screen),
      (route) => route.isFirst,
    );
  }

  @override
  Widget build(BuildContext context) {
    final details = [
      kit.manufacturer,
      kit.scale,
    ].where((s) => s.isNotEmpty).join(' · ');
    Widget step(String label, {bool current = false, VoidCallback? onTap}) {
      return Padding(
        padding: const EdgeInsets.only(left: 8),
        child: Material(
          color: current
              ? AppColors.text
              : onTap != null
              ? const Color(0xFFE6E3DC)
              : Colors.transparent,
          shape: const StadiumBorder(),
          child: InkWell(
            customBorder: const StadiumBorder(),
            onTap: onTap,
            child: Container(
              height: kMinTouchTarget,
              padding: const EdgeInsets.symmetric(horizontal: 14),
              alignment: Alignment.center,
              child: Text(
                label,
                style: TextStyle(
                  fontSize: 14,
                  fontWeight: current ? FontWeight.w500 : FontWeight.w400,
                  color: current
                      ? AppColors.railTextSelected
                      : onTap != null
                      ? const Color(0xFF3A3F44)
                      : AppColors.textSecondary,
                ),
              ),
            ),
          ),
        ),
      );
    }

    final header = Container(
      height: 76,
      padding: const EdgeInsets.symmetric(horizontal: 24),
      decoration: const BoxDecoration(
        color: AppColors.surface,
        border: Border(bottom: BorderSide(color: AppColors.borderLight)),
      ),
      child: Row(
        children: [
          IconButton(
            onPressed: () => Navigator.pop(context),
            icon: const Icon(Icons.arrow_back),
            tooltip: 'Retour',
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                if (details.isNotEmpty)
                  Text(
                    details,
                    style: const TextStyle(
                      fontSize: 13,
                      color: AppColors.textSecondary,
                    ),
                  ),
                Text(
                  kit.name,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontFamily: AppFonts.title,
                    fontWeight: FontWeight.w600,
                    fontSize: 20,
                  ),
                ),
              ],
            ),
          ),
          step(
            '1 Fiche',
            onTap: () => Navigator.of(context).push(
              MaterialPageRoute<void>(
                fullscreenDialog: true,
                builder: (_) => KitFormScreen(kit: kit),
              ),
            ),
          ),
          if (current.startsWith('2'))
            step(current, current: true)
          else
            step(
              '2 Notice',
              onTap: () => _open(context, ManualScreen(kitId: kit.id)),
            ),
          if (current.startsWith('3'))
            step(current, current: true)
          else
            step(
              '3 Palette',
              onTap: () => _open(context, PaletteScreen(kitId: kit.id)),
            ),
          if (current.startsWith('4'))
            step(current, current: true)
          else
            step(
              '4 Pastilles',
              onTap: () => _open(context, PlacementScreen(kitId: kit.id)),
            ),
        ],
      ),
    );
    if (kit.status != KitStatus.notStarted) return header;
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        header,
        _PrepareBar(kitId: kit.id),
      ],
    );
  }
}

/// Shown while the kit is in the box stash: preparing it is Eric's choice
/// (parcours 1, decided on 06/12/2026).
class _PrepareBar extends ConsumerWidget {
  const _PrepareBar({required this.kitId});

  final int kitId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 10),
      decoration: const BoxDecoration(
        color: AppColors.background,
        border: Border(bottom: BorderSide(color: AppColors.borderLight)),
      ),
      child: Row(
        children: [
          const Icon(
            Icons.inventory_2_outlined,
            color: AppColors.textSecondary,
          ),
          const SizedBox(width: 12),
          const Expanded(
            child: Text(
              'Cette maquette est dans le stock de boîtes. Préparez-la quand '
              'vous ouvrez la boîte : notice, couleurs, grappes et étapes.',
              style: TextStyle(fontSize: 14, color: AppColors.textSecondary),
            ),
          ),
          const SizedBox(width: 16),
          FilledButton(
            onPressed: () => ref
                .read(kitRepositoryProvider)
                .setStatus(kitId, KitStatus.preparing),
            child: const Text('Préparer la maquette'),
          ),
        ],
      ),
    );
  }
}

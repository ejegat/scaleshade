import 'package:material_ui/material_ui.dart';

import '../theme/app_colors.dart';

/// White header of a full-screen page (screen 10): close button, title and
/// an optional grey badge on the right.
class ScreenHeader extends StatelessWidget {
  const ScreenHeader({super.key, required this.title, this.badge});

  final String title;
  final String? badge;

  @override
  Widget build(BuildContext context) {
    return Container(
      height: 76,
      padding: const EdgeInsets.symmetric(horizontal: 32),
      decoration: const BoxDecoration(
        color: AppColors.surface,
        border: Border(bottom: BorderSide(color: AppColors.borderLight)),
      ),
      child: Row(
        children: [
          IconButton(
            onPressed: () => Navigator.pop(context),
            icon: const Icon(Icons.close),
            tooltip: 'Fermer',
          ),
          const SizedBox(width: 16),
          Text(title, style: Theme.of(context).textTheme.headlineSmall),
          const Spacer(),
          if (badge case final badge?)
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
              decoration: BoxDecoration(
                color: const Color(0xFFE6E3DC),
                borderRadius: BorderRadius.circular(18),
              ),
              child: Text(
                badge,
                style: const TextStyle(fontSize: 14, color: Color(0xFF3A3F44)),
              ),
            ),
        ],
      ),
    );
  }
}

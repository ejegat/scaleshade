import 'package:material_ui/material_ui.dart';

import '../theme/app_colors.dart';

/// White card with a title, a scrolling list and a footer.
class ManagePanel extends StatelessWidget {
  const ManagePanel({
    super.key,
    required this.title,
    required this.children,
    required this.footer,
  });

  final String title;
  final List<Widget> children;
  final Widget footer;

  @override
  Widget build(BuildContext context) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(title, style: Theme.of(context).textTheme.headlineSmall),
            const SizedBox(height: 12),
            Expanded(child: ListView(children: children)),
            const SizedBox(height: 8),
            footer,
          ],
        ),
      ),
    );
  }
}

enum _TileAction { rename, delete }

/// A brand or range line with a "⋮" menu (Renommer / Supprimer).
class ManageTile extends StatelessWidget {
  const ManageTile({
    super.key,
    required this.title,
    required this.subtitle,
    required this.onRename,
    required this.onDelete,
    this.selected = false,
    this.onTap,
  });

  final String title;
  final String subtitle;
  final bool selected;
  final VoidCallback? onTap;
  final VoidCallback onRename;
  final VoidCallback onDelete;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Material(
        color: selected ? const Color(0xFFFDF4EC) : const Color(0xFFF7F5F1),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(12),
          side: selected
              ? const BorderSide(color: AppColors.accent, width: 2)
              : BorderSide.none,
        ),
        child: ListTile(
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
          ),
          onTap: onTap,
          title: Text(
            title,
            style: const TextStyle(fontWeight: FontWeight.w600),
          ),
          subtitle: Text(subtitle),
          trailing: PopupMenuButton<_TileAction>(
            tooltip: 'Actions',
            onSelected: (action) => switch (action) {
              _TileAction.rename => onRename(),
              _TileAction.delete => onDelete(),
            },
            itemBuilder: (_) => const [
              PopupMenuItem(value: _TileAction.rename, child: Text('Renommer')),
              PopupMenuItem(
                value: _TileAction.delete,
                child: Text(
                  'Supprimer',
                  style: TextStyle(color: AppColors.missingText),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

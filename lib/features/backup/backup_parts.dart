import 'package:material_ui/material_ui.dart';

import '../../core/theme/nuancier_style.dart';
import '../../core/utils/plural.dart';
import 'backup_manifest.dart';

/// White framed half of the Sauvegarde screen, with its title.
class BackupPane extends StatelessWidget {
  const BackupPane({super.key, required this.title, required this.children});

  final String title;
  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    final style = context.nuancier;
    return Container(
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        color: style.surface,
        border: Border.all(color: style.outline),
        borderRadius: BorderRadius.circular(NuancierMetrics.radius),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Semantics(
            header: true,
            child: Text(title, style: Theme.of(context).textTheme.titleLarge),
          ),
          const SizedBox(height: 24),
          ...children,
        ],
      ),
    );
  }
}

/// A small grey label above its value.
class BackupFact extends StatelessWidget {
  const BackupFact({super.key, required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: textTheme.labelMedium?.copyWith(
            color: context.nuancier.mutedText,
          ),
        ),
        const SizedBox(height: NuancierMetrics.gapXs),
        Text(
          value,
          style: textTheme.titleMedium?.copyWith(
            fontFeatures: const [FontFeature.tabularFigures()],
          ),
        ),
      ],
    );
  }
}

/// An outcome: icon and words in a status colour.
class BackupMessage extends StatelessWidget {
  const BackupMessage({
    super.key,
    required this.icon,
    required this.color,
    required this.text,
  });

  final IconData icon;
  final Color color;
  final String text;

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Icon(icon, size: 20, color: color),
        const SizedBox(width: NuancierMetrics.gapS),
        Expanded(
          child: Text(
            text,
            style: Theme.of(context).textTheme.bodyLarge
                ?.copyWith(color: color, fontWeight: FontWeight.w600),
          ),
        ),
      ],
    );
  }
}

/// "7 maquettes, 91 pages, 31 pots".
String countsText(BackupCounts counts) => [
  plural(counts.kits, 'maquette'),
  plural(counts.pages, 'page'),
  plural(counts.pots, 'pot'),
].join(', ');

/// "01/01/2027 à 14:39".
String dateAndHour(DateTime at) {
  String two(int n) => n.toString().padLeft(2, '0');
  return '${two(at.day)}/${two(at.month)}/${at.year} '
      'à ${two(at.hour)}:${two(at.minute)}';
}

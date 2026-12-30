/// What the step holds, in the panel of the guided entry: its list and its
/// summary.
library;

import 'package:material_ui/material_ui.dart';

import '../../core/database/app_database.dart' show ColourMark, StepLink;
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_theme.dart';
import '../../core/utils/plural.dart';
import '../../core/widgets/nuancier_buttons.dart';
import '../../core/widgets/swatch_dot.dart';
import '../steps/step_links.dart';
import 'guided_entry.dart';
import 'placement_repository.dart';
import 'step_page_view.dart';
import 'step_view.dart';

/// The step's placed parts, step references and decals, and its marks with
/// no part (« à vérifier »).
class StepContents extends StatelessWidget {
  const StepContents({
    super.key,
    required this.view,
    required this.decalRows,
    required this.onToggleAfter,
    required this.onOpenStep,
    required this.onRemoveLink,
    required this.onStartsSubassembly,
    required this.onTapPart,
    required this.onTapMark,
  });

  final StepView view;

  /// In a variant (brick 9), the parts, references and marks are the
  /// original's: only colours change.
  bool get readOnly => view.variantId != null;

  /// One line per decal, made by the « Décal » tool.
  final List<Widget> decalRows;

  /// « Toute l'étape après montage », or back to before.
  final VoidCallback onToggleAfter;

  /// The step of that number, taken up by this one.
  final ValueChanged<int> onOpenStep;
  final ValueChanged<StepLink> onRemoveLink;
  final ValueChanged<bool> onStartsSubassembly;
  final ValueChanged<PlacedPart> onTapPart;
  final ValueChanged<ColourMark> onTapMark;

  @override
  Widget build(BuildContext context) {
    final parts = [...view.parts]
      ..sort((a, b) => comparePartReferences(a.partLabel, b.partLabel));
    // A mark to share out comes once per colour it can take.
    final loose = <int, List<ColourMark>>{};
    for (final m in marksWithoutPart(view.marks, view.parts)) {
      loose.putIfAbsent(m.id, () => []).add(m);
    }
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(
          'Dans cette étape',
          style: Theme.of(context).textTheme.titleMedium,
        ),
        const SizedBox(height: 4),
        Text(
          '${plural(parts.length, 'pièce')} · '
          '${plural(view.markCount, 'repère')} de couleur'
          '${view.decals.isEmpty ? '' : ' · ${plural(view.decals.length, 'décalque')}'}',
          style: const TextStyle(fontSize: 13, color: AppColors.textSecondary),
        ),
        // Ergonomics lot 6: the whole step painted after assembly, or back.
        if (view.hasColours && !readOnly)
          Align(
            alignment: AlignmentDirectional.centerStart,
            child: UnderlineButton(
              onPressed: onToggleAfter,
              label: view.allAfter
                  ? 'Toute l’étape avant montage'
                  : 'Toute l’étape après montage',
            ),
          ),
        const SizedBox(height: 8),
        // Ergonomics lot 7: steps taken up, and a step starting apart.
        for (final link in view.links)
          _LinkRow(
            label: view.linkLabel(link),
            title: switch (view.stepNumbers[link.fromStepId]) {
              final n? => 'Reprend l’étape $n',
              null => 'Étape reprise disparue',
            },
            note: isOutOfOrder(link, view.stepNumbers)
                ? 'à vérifier : elle ne vient plus avant'
                : null,
            onTap: switch (view.stepNumbers[link.fromStepId]) {
              final n? => () => onOpenStep(n),
              null => null,
            },
            onRemove: readOnly ? null : () => onRemoveLink(link),
          ),
        if (view.step.step.number > 1 && !readOnly)
          _SubassemblyBox(
            value: view.step.step.startsSubassembly,
            onChanged: onStartsSubassembly,
          ),
        if (parts.isEmpty &&
            loose.isEmpty &&
            view.links.isEmpty &&
            view.decals.isEmpty)
          const Padding(
            padding: EdgeInsets.symmetric(vertical: 8),
            child: Text(
              'Rien de posé sur cette étape.',
              style: TextStyle(color: AppColors.textSecondary),
            ),
          ),
        for (final p in parts)
          _EntryRow(
            title: p.partLabel,
            looks: [for (final c in p.colours) ?view.looks[c.swatchId]],
            note: [
              if (p.colours.isEmpty) 'sans peinture' else ?view.afterText(p),
              if (p.toShare) 'à répartir',
              if (p.retouched) 'retouchée',
              if (p.toCheck) 'à vérifier',
            ].join(' · '),
            toCheck: p.toShare || p.toCheck,
            onTap: () => onTapPart(p),
          ),
        for (final marks in loose.values)
          _EntryRow(
            title: 'Repère sans pièce',
            looks: [for (final m in marks) ?view.looks[m.swatchId]],
            note: [
              if (marks.length > 1)
                'à répartir'
              else if (!readOnly)
                'à vérifier',
              ?view.afterNote(marks.first.paintAfterStepId),
            ].join(' · '),
            toCheck: marks.length > 1 || !readOnly,
            onTap: () => onTapMark(marks.first),
          ),
        // Brick 10b: the decals, apart from the parts.
        if (view.decals.isNotEmpty) ...[
          const SizedBox(height: 8),
          Text(
            'Décalques',
            style: Theme.of(context).textTheme.labelSmall
                ?.copyWith(color: AppColors.textSecondary),
          ),
          ...decalRows,
        ],
      ],
    );
  }
}

/// What the step holds, always in view: parts, marks, marks to check.
class StepSummary extends StatelessWidget {
  const StepSummary({super.key, required this.view});

  final StepView view;

  @override
  Widget build(BuildContext context) {
    if (view.marking) {
      return Text(
        'Ce marquage : ${plural(view.decals.length, 'décalque')}',
        style: const TextStyle(fontSize: 14),
      );
    }
    final loose = marksWithoutPart(view.marks, view.parts).length;
    return Text.rich(
      TextSpan(
        children: [
          TextSpan(
            text:
                'Cette étape : ${plural(view.parts.length, 'pièce')}, '
                '${plural(view.marks.length, 'repère')}'
                '${view.decals.isEmpty ? '' : ', ${plural(view.decals.length, 'décalque')}'}',
          ),
          if (loose > 0)
            TextSpan(
              text:
                  ' · ${plural(loose, 'repère')} sans pièce, '
                  'à vérifier',
              style: const TextStyle(
                color: AppColors.toCheckText,
                fontWeight: FontWeight.w600,
              ),
            ),
        ],
      ),
      style: const TextStyle(fontSize: 14),
    );
  }
}

/// A step reference in the step's list: « ↩ 8 Reprend l'étape 8 »
/// (touched: on to step 8) and « Retirer ».
class _LinkRow extends StatelessWidget {
  const _LinkRow({
    required this.label,
    required this.title,
    required this.onTap,
    required this.onRemove,
    this.note,
  });

  final String label;
  final String title;
  final String? note;
  final VoidCallback? onTap;
  final VoidCallback? onRemove;

  @override
  Widget build(BuildContext context) {
    final toCheck = note != null;
    return Padding(
      padding: const EdgeInsets.only(bottom: 4),
      child: Material(
        color: toCheck ? AppColors.toCheck : Colors.transparent,
        borderRadius: BorderRadius.circular(4),
        child: Row(
          children: [
            Expanded(
              child: InkWell(
                borderRadius: BorderRadius.circular(4),
                onTap: onTap,
                child: Container(
                  constraints: const BoxConstraints(minHeight: kMinTouchTarget),
                  padding: const EdgeInsets.symmetric(
                    horizontal: 8,
                    vertical: 6,
                  ),
                  child: Row(
                    children: [
                      Container(
                        height: 24,
                        padding: const EdgeInsets.symmetric(horizontal: 6),
                        alignment: Alignment.center,
                        decoration: BoxDecoration(
                          color: AppColors.text,
                          borderRadius: BorderRadius.circular(4),
                        ),
                        child: Text(
                          label,
                          style: const TextStyle(
                            fontSize: 13,
                            fontWeight: FontWeight.w600,
                            color: AppColors.surface,
                          ),
                        ),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(title, style: const TextStyle(fontSize: 15)),
                            if (note case final note?)
                              Text(
                                note,
                                style: const TextStyle(
                                  fontSize: 12,
                                  color: AppColors.toCheckText,
                                ),
                              ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
            if (onRemove case final onRemove?)
              UnderlineButton(onPressed: onRemove, label: 'Retirer'),
          ],
        ),
      ),
    );
  }
}

/// « Sous-ensemble à part »: the step starts from loose parts instead of
/// going on from the step before.
class _SubassemblyBox extends StatelessWidget {
  const _SubassemblyBox({required this.value, required this.onChanged});

  final bool value;
  final ValueChanged<bool> onChanged;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      borderRadius: BorderRadius.circular(4),
      onTap: () => onChanged(!value),
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 4),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Checkbox(
              value: value,
              activeColor: AppColors.text,
              onChanged: (v) => onChanged(v ?? false),
            ),
            const SizedBox(width: 4),
            const Expanded(
              child: Padding(
                padding: EdgeInsets.only(top: 10),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Sous-ensemble à part',
                      style: TextStyle(fontSize: 15),
                    ),
                    SizedBox(height: 2),
                    Text(
                      'L’étape part de pièces en vrac, sans continuer l’étape '
                      'précédente.',
                      style: TextStyle(
                        fontSize: 12,
                        color: AppColors.textSecondary,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// One line of the step's list: a placed part with its colours, or a mark
/// with no part (to check).
class _EntryRow extends StatelessWidget {
  const _EntryRow({
    required this.title,
    required this.looks,
    required this.onTap,
    this.note,
    this.toCheck = false,
  });

  final String title;
  final List<SwatchLook> looks;
  final String? note;
  final bool toCheck;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 4),
      child: Material(
        color: toCheck ? AppColors.toCheck : Colors.transparent,
        borderRadius: BorderRadius.circular(8),
        child: InkWell(
          borderRadius: BorderRadius.circular(8),
          onTap: onTap,
          child: Container(
            constraints: const BoxConstraints(minHeight: kMinTouchTarget),
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
            child: Row(
              children: [
                Expanded(
                  child: Text(
                    title,
                    style: TextStyle(
                      fontWeight: FontWeight.w600,
                      color: toCheck ? AppColors.toCheckText : AppColors.text,
                    ),
                  ),
                ),
                for (final look in looks) ...[
                  SwatchDot(number: look.number, color: look.color, size: 26),
                  const SizedBox(width: 4),
                ],
                if (note != null && note!.isNotEmpty)
                  Padding(
                    padding: const EdgeInsets.only(left: 4),
                    child: Text(
                      note!,
                      style: TextStyle(
                        fontSize: 13,
                        color: toCheck
                            ? AppColors.toCheckText
                            : AppColors.textSecondary,
                      ),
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

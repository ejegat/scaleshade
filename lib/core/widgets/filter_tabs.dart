import 'package:material_ui/material_ui.dart';

import '../theme/nuancier_style.dart';

/// One choice of a [FilterTabs] group.
@immutable
class FilterOption<T> {
  const FilterOption(this.value, this.label);

  final T value;

  /// Text shown to the user (from the localization files).
  final String label;
}

/// Single-choice filter as underlined tabs (Nuancier style).
///
/// The selected tab is ink, weight 600, with a 3 px underline; the others are
/// muted with no underline. This stays distinct from `UnderlineButton`
/// (2 px underline on every action).
class FilterTabs<T> extends StatelessWidget {
  const FilterTabs({
    super.key,
    required this.options,
    required this.selected,
    required this.onSelected,
  });

  final List<FilterOption<T>> options;
  final T selected;
  final ValueChanged<T> onSelected;

  @override
  Widget build(BuildContext context) {
    return Wrap(
      spacing: NuancierMetrics.gapL + NuancierMetrics.gapXs,
      children: [
        for (final option in options)
          _FilterTab(
            label: option.label,
            selected: option.value == selected,
            onTap: () => onSelected(option.value),
          ),
      ],
    );
  }
}

/// A group of filter tabs (or any control) under a small grey title, so
/// several groups on one line still read as groups.
class FilterGroup extends StatelessWidget {
  const FilterGroup({super.key, required this.title, required this.child});

  final String title;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(
          title,
          style: Theme.of(context).textTheme.labelSmall
              ?.copyWith(color: context.nuancier.mutedText),
        ),
        child,
      ],
    );
  }
}

class _FilterTab extends StatelessWidget {
  const _FilterTab({
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final style = context.nuancier;
    final textStyle = Theme.of(context).textTheme.labelLarge?.copyWith(
      color: selected ? style.ink : style.mutedText,
      fontWeight: selected ? FontWeight.w600 : FontWeight.w400,
    );

    return Semantics(
      button: true,
      selected: selected,
      inMutuallyExclusiveGroup: true,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(NuancierMetrics.radius),
        child: ConstrainedBox(
          constraints: const BoxConstraints(
            minHeight: NuancierMetrics.minTouchTarget,
          ),
          child: Center(
            widthFactor: 1,
            heightFactor: 1,
            child: DecoratedBox(
              decoration: BoxDecoration(
                border: Border(
                  bottom: BorderSide(
                    color: selected ? style.ink : Colors.transparent,
                    width: NuancierMetrics.underlineWidth,
                  ),
                ),
              ),
              child: Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: NuancierMetrics.gapXs,
                  vertical: NuancierMetrics.gapXs,
                ),
                child: Text(label, style: textStyle),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

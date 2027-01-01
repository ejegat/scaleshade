import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../features/backup/backup_screen.dart';
import '../../features/backup/data_host.dart';
import '../../features/catalog/catalog_screen.dart';
import '../../features/kits/kits_screen.dart';
import '../../features/markers/training_screen.dart';
import '../../features/shopping/ordered_screen.dart';
import '../../features/shopping/shopping_screen.dart';
import '../../features/stock/stock_screen.dart';
import '../app_info.dart';
import '../theme/app_colors.dart';
import '../theme/nuancier_style.dart';
import '../widgets/nuancier_buttons.dart';

/// Main layout: dark navigation rail on the left, current section on the
/// right.
///
/// The rail groups its entries by family (ergonomics lot 9): kits, then
/// paints, with Apprentissage and Sauvegarde at the bottom above the version.
class HomeShell extends ConsumerStatefulWidget {
  const HomeShell({super.key});

  /// Finds the rail in tests (the section titles repeat its labels).
  static const railKey = Key('home-rail');

  @override
  ConsumerState<HomeShell> createState() => _HomeShellState();
}

class _Section {
  const _Section(
    this.label,
    this.icon,
    this.selectedIcon,
    this.screen, {
    this.countsOrders = false,
  });

  final String label;
  final IconData icon;
  final IconData selectedIcon;
  final Widget screen;

  /// Shows the number of articles waiting to be received on its icon.
  final bool countsOrders;
}

class _Group {
  const _Group(this.title, this.sections);

  final String title;
  final List<_Section> sections;
}

const _groups = [
  _Group('Maquettes', [
    _Section(
      'En cours',
      Icons.view_in_ar_outlined,
      Icons.view_in_ar,
      KitsScreen(scope: KitsScope.started),
    ),
    _Section(
      'Réserve',
      Icons.inventory_2_outlined,
      Icons.inventory_2,
      KitsScreen(scope: KitsScope.stash),
    ),
  ]),
  _Group('Atelier', [
    _Section(
      'Stock',
      Icons.format_color_fill_outlined,
      Icons.format_color_fill,
      StockScreen(),
    ),
    _Section(
      'Nuancier',
      Icons.palette_outlined,
      Icons.palette,
      CatalogScreen(),
    ),
    _Section(
      'Achats',
      Icons.shopping_cart_outlined,
      Icons.shopping_cart,
      ShoppingScreen(),
    ),
    _Section(
      'Commandé',
      Icons.local_shipping_outlined,
      Icons.local_shipping,
      OrderedScreen(),
      countsOrders: true,
    ),
  ]),
];

/// Kept apart, at the bottom of the rail.
const _training = _Section(
  'Apprentissage',
  Icons.center_focus_strong_outlined,
  Icons.center_focus_strong,
  TrainingScreen(),
);

const _backup = _Section(
  'Sauvegarde',
  Icons.save_outlined,
  Icons.save,
  BackupScreen(),
);

/// Every section in rail order: the index of the IndexedStack.
final _sections = [
  for (final group in _groups) ...group.sections,
  _training,
  _backup,
];

class _HomeShellState extends ConsumerState<HomeShell> {
  /// Opens on the kits in progress.
  int _selectedIndex = 0;

  @override
  void initState() {
    super.initState();
    // A restore just made, or one that did not finish (lot 18b).
    final message = ref.read(startMessageProvider);
    if (message == null) return;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      showDialog<void>(
        context: context,
        builder: (context) => AlertDialog(
          title: const Text('Sauvegarde'),
          content: SizedBox(width: 480, child: Text(message)),
          actions: [
            SwatchButton(
              label: 'Compris',
              onPressed: () => Navigator.pop(context),
            ),
          ],
        ),
      );
    });
  }

  void _select(int index) {
    if (index == _selectedIndex) return;
    // A notice belongs to the screen being left.
    ScaffoldMessenger.of(context).hideCurrentSnackBar();
    setState(() => _selectedIndex = index);
  }

  @override
  Widget build(BuildContext context) {
    final waiting = ref.watch(orderedCountProvider);

    Widget entry(_Section section) {
      final index = _sections.indexOf(section);
      return _RailEntry(
        section: section,
        selected: index == _selectedIndex,
        count: section.countsOrders ? waiting : 0,
        onTap: () => _select(index),
      );
    }

    return Scaffold(
      body: Row(
        children: [
          _Rail(
            key: HomeShell.railKey,
            top: [
              for (final (i, group) in _groups.indexed) ...[
                if (i > 0) const _RailDivider(),
                _RailGroupTitle(group.title),
                for (final section in group.sections) entry(section),
              ],
            ],
            bottom: [const _RailDivider(), entry(_training), entry(_backup)],
          ),
          // IndexedStack keeps each section's state (scroll, search…) when
          // switching back and forth.
          Expanded(
            child: SafeArea(
              left: false,
              child: IndexedStack(
                index: _selectedIndex,
                children: [for (final section in _sections) section.screen],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// Dark column: logo, [top] entries, free space, [bottom] entries and the
/// version. It fits a 1280×800 tablet without scrolling; on a shorter
/// window it scrolls instead of overflowing.
class _Rail extends StatelessWidget {
  const _Rail({super.key, required this.top, required this.bottom});

  static const width = 112.0;

  final List<Widget> top;
  final List<Widget> bottom;

  @override
  Widget build(BuildContext context) {
    return ColoredBox(
      color: AppColors.rail,
      child: SafeArea(
        right: false,
        child: SizedBox(
          width: width,
          child: LayoutBuilder(
            builder: (context, constraints) => SingleChildScrollView(
              child: ConstrainedBox(
                constraints: BoxConstraints(minHeight: constraints.maxHeight),
                child: IntrinsicHeight(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      const _RailLogo(),
                      ...top,
                      const Spacer(),
                      ...bottom,
                      const _RailVersion(),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _RailLogo extends StatelessWidget {
  const _RailLogo();

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: NuancierMetrics.gapM),
      child: Center(
        child: Semantics(
          label: 'ScaleShade',
          image: true,
          child: ClipRRect(
            borderRadius: BorderRadius.circular(NuancierMetrics.radius),
            child: Image.asset(
              'assets/images/logo.png',
              width: 40,
              height: 40,
              cacheWidth: 120,
            ),
          ),
        ),
      ),
    );
  }
}

/// Small grey family title, like the filter titles of the Stock screen.
/// Not tappable.
class _RailGroupTitle extends StatelessWidget {
  const _RailGroupTitle(this.title);

  final String title;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(
        NuancierMetrics.gapM,
        NuancierMetrics.gapXs,
        NuancierMetrics.gapM,
        NuancierMetrics.gapXs,
      ),
      child: Semantics(
        header: true,
        child: Text(
          title,
          style: Theme.of(context).textTheme.labelSmall
              ?.copyWith(color: AppColors.railGroupTitle),
        ),
      ),
    );
  }
}

/// Thin line between the families.
class _RailDivider extends StatelessWidget {
  const _RailDivider();

  @override
  Widget build(BuildContext context) {
    return Container(
      height: 1,
      margin: const EdgeInsets.symmetric(
        horizontal: 14,
        vertical: NuancierMetrics.gapS,
      ),
      color: AppColors.railDivider,
    );
  }
}

/// One entry: icon above its label. The chosen one has a 3 px orange line
/// on its left edge and white icon and label (no rounded background).
class _RailEntry extends StatelessWidget {
  const _RailEntry({
    required this.section,
    required this.selected,
    required this.count,
    required this.onTap,
  });

  final _Section section;
  final bool selected;
  final int count;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final color = selected ? AppColors.railTextSelected : AppColors.railText;
    return Semantics(
      button: true,
      selected: selected,
      child: InkWell(
        onTap: onTap,
        splashColor: Colors.transparent,
        highlightColor: AppColors.railDivider,
        child: ConstrainedBox(
          constraints: const BoxConstraints(
            minHeight: NuancierMetrics.minTouchTarget,
          ),
          child: Stack(
            alignment: Alignment.topCenter,
            children: [
              if (selected)
                const Positioned(
                  left: 0,
                  top: NuancierMetrics.gapS,
                  bottom: NuancierMetrics.gapS,
                  width: NuancierMetrics.underlineWidth,
                  child: ColoredBox(color: AppColors.accent),
                ),
              Padding(
                // The whole rail fits in 800 px with text enlarged to 1.3.
                padding: const EdgeInsets.symmetric(vertical: 9),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    _RailIcon(
                      selected ? section.selectedIcon : section.icon,
                      color: color,
                      count: count,
                    ),
                    const SizedBox(height: 3),
                    Text(
                      section.label,
                      textAlign: TextAlign.center,
                      maxLines: 1,
                      style: TextStyle(
                        color: color,
                        fontSize: 12,
                        fontWeight: selected
                            ? FontWeight.w600
                            : FontWeight.w400,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Which build a test note is about.
class _RailVersion extends StatelessWidget {
  const _RailVersion();

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(
        NuancierMetrics.gapS,
        NuancierMetrics.gapXs,
        NuancierMetrics.gapS,
        NuancierMetrics.gapM,
      ),
      child: Text(
        'v$appVersion · $appBuild\n$buildDate',
        textAlign: TextAlign.center,
        style: const TextStyle(
          fontSize: 11,
          height: 1.45,
          color: AppColors.railText,
          fontFeatures: [FontFeature.tabularFigures()],
        ),
      ),
    );
  }
}

/// A rail icon with a figure in a small light square at its top right
/// (ergonomics lot 5), hidden at 0.
class _RailIcon extends StatelessWidget {
  const _RailIcon(this.icon, {required this.color, required this.count});

  final IconData icon;
  final Color color;
  final int count;

  @override
  Widget build(BuildContext context) {
    final glyph = Icon(icon, size: 22, color: color);
    if (count == 0) return glyph;
    return Semantics(
      label: '${count > 99 ? '99+' : count} en attente',
      child: Stack(
        clipBehavior: Clip.none,
        children: [
          glyph,
          Positioned(
            top: -10,
            left: 14,
            child: ExcludeSemantics(
              child: Container(
                constraints: const BoxConstraints(minWidth: 20),
                height: 20,
                padding: const EdgeInsets.symmetric(horizontal: 5),
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: AppColors.background,
                  borderRadius: BorderRadius.circular(NuancierMetrics.radius),
                ),
                child: Text(
                  count > 99 ? '99+' : '$count',
                  style: const TextStyle(
                    color: AppColors.text,
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                    fontFeatures: [FontFeature.tabularFigures()],
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

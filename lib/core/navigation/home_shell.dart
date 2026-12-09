import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../features/catalog/catalog_screen.dart';
import '../../features/kits/kits_screen.dart';
import '../../features/markers/training_screen.dart';
import '../../features/shopping/ordered_screen.dart';
import '../../features/shopping/shopping_screen.dart';
import '../../features/stock/stock_screen.dart';
import '../app_info.dart';
import '../theme/app_colors.dart';

/// Main layout: dark navigation rail on the left, current section on the
/// right.
class HomeShell extends ConsumerStatefulWidget {
  const HomeShell({super.key});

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

const _sections = [
  _Section(
    'Apprentissage',
    Icons.center_focus_strong_outlined,
    Icons.center_focus_strong,
    TrainingScreen(),
  ),
  _Section(
    'Maquettes',
    Icons.inventory_2_outlined,
    Icons.inventory_2,
    KitsScreen(),
  ),
  _Section(
    'Stock',
    Icons.format_color_fill_outlined,
    Icons.format_color_fill,
    StockScreen(),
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
  _Section('Catalogue', Icons.palette_outlined, Icons.palette, CatalogScreen()),
];

class _HomeShellState extends ConsumerState<HomeShell> {
  /// Opens on the kits (Apprentissage comes first in the rail).
  int _selectedIndex = 1;

  @override
  Widget build(BuildContext context) {
    final waiting = ref.watch(orderedCountProvider);
    return Scaffold(
      body: Row(
        children: [
          NavigationRail(
            selectedIndex: _selectedIndex,
            onDestinationSelected: (index) {
              // A notice belongs to the screen being left.
              ScaffoldMessenger.of(context).hideCurrentSnackBar();
              setState(() => _selectedIndex = index);
            },
            labelType: NavigationRailLabelType.all,
            minWidth: 88,
            groupAlignment: -1,
            backgroundColor: AppColors.rail,
            indicatorColor: AppColors.railSelected,
            indicatorShape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(12),
            ),
            selectedIconTheme: const IconThemeData(
              color: AppColors.railTextSelected,
            ),
            unselectedIconTheme: const IconThemeData(color: AppColors.railText),
            selectedLabelTextStyle: const TextStyle(
              color: AppColors.railTextSelected,
              fontSize: 12,
              fontWeight: FontWeight.w500,
            ),
            unselectedLabelTextStyle: const TextStyle(
              color: AppColors.railText,
              fontSize: 12,
            ),
            leading: Padding(
              padding: const EdgeInsets.only(top: 16, bottom: 24),
              child: Semantics(
                label: 'ScaleShade',
                image: true,
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(10),
                  child: Image.asset(
                    'assets/images/logo.png',
                    width: 44,
                    height: 44,
                    cacheWidth: 132,
                  ),
                ),
              ),
            ),
            // Which build a test note is about.
            trailingAtBottom: true,
            trailing: Padding(
              padding: const EdgeInsets.fromLTRB(8, 12, 8, 16),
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
            ),
            destinations: [
              for (final section in _sections)
                NavigationRailDestination(
                  icon: _RailIcon(
                    section.icon,
                    count: section.countsOrders ? waiting : 0,
                  ),
                  selectedIcon: _RailIcon(
                    section.selectedIcon,
                    count: section.countsOrders ? waiting : 0,
                  ),
                  label: Text(section.label),
                  padding: const EdgeInsets.symmetric(vertical: 4),
                ),
            ],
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

/// A rail icon with a figure in a small light square (ergonomics lot 5),
/// hidden at 0.
class _RailIcon extends StatelessWidget {
  const _RailIcon(this.icon, {required this.count});

  final IconData icon;
  final int count;

  @override
  Widget build(BuildContext context) {
    if (count == 0) return Icon(icon);
    return Semantics(
      label: '${count > 99 ? '99+' : count} en attente',
      child: Stack(
        clipBehavior: Clip.none,
        children: [
          Icon(icon),
          Positioned(
            top: -10,
            left: 16,
            child: ExcludeSemantics(
              child: Container(
                constraints: const BoxConstraints(minWidth: 20),
                height: 20,
                padding: const EdgeInsets.symmetric(horizontal: 5),
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: AppColors.background,
                  borderRadius: BorderRadius.circular(4),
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

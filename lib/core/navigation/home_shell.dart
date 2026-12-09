import 'package:material_ui/material_ui.dart';

import '../../features/catalog/catalog_screen.dart';
import '../../features/kits/kits_screen.dart';
import '../../features/markers/training_screen.dart';
import '../../features/shopping/shopping_screen.dart';
import '../../features/stock/stock_screen.dart';
import '../app_info.dart';
import '../theme/app_colors.dart';

/// Main layout: dark navigation rail on the left, current section on the
/// right.
class HomeShell extends StatefulWidget {
  const HomeShell({super.key});

  @override
  State<HomeShell> createState() => _HomeShellState();
}

class _Section {
  const _Section(this.label, this.icon, this.selectedIcon, this.screen);

  final String label;
  final IconData icon;
  final IconData selectedIcon;
  final Widget screen;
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
  _Section('Catalogue', Icons.palette_outlined, Icons.palette, CatalogScreen()),
];

class _HomeShellState extends State<HomeShell> {
  /// Opens on the kits (Apprentissage comes first in the rail).
  int _selectedIndex = 1;

  @override
  Widget build(BuildContext context) {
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
                  icon: Icon(section.icon),
                  selectedIcon: Icon(section.selectedIcon),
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

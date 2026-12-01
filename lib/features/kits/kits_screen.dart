import 'package:material_ui/material_ui.dart';

import '../../core/widgets/section_page.dart';

/// Kits list (brick 2).
class KitsScreen extends StatelessWidget {
  const KitsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return const SectionPage(
      title: 'Maquettes',
      child: ComingSoon(
        icon: Icons.inventory_2_outlined,
        message: 'Vos maquettes et le stock de boîtes arriveront ici.',
      ),
    );
  }
}

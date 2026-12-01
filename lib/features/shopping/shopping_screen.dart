import 'package:material_ui/material_ui.dart';

import '../../core/widgets/section_page.dart';

/// Shopping list (brick 8).
class ShoppingScreen extends StatelessWidget {
  const ShoppingScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return const SectionPage(
      title: "Liste d'achats",
      child: ComingSoon(
        icon: Icons.shopping_cart_outlined,
        message: 'Les peintures à acheter arriveront ici.',
      ),
    );
  }
}

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/theme/app_colors.dart';
import '../../core/theme/nuancier_style.dart';
import '../../core/utils/plural.dart';
import '../../core/widgets/notice_bar.dart';
import '../../core/widgets/nuancier_buttons.dart';
import '../../core/widgets/nuancier_counter.dart';
import '../../core/widgets/paint_card.dart';
import '../../core/widgets/section_page.dart';
import '../../core/widgets/status_tag.dart';
import 'purchase_list.dart';
import 'purchase_repository.dart';
import 'shopping_list.dart';
import 'shopping_screen.dart' show lineIcon;

/// Number of articles ordered and not received yet: the figure on the
/// « Commandé » icon of the rail.
final orderedCountProvider = Provider<int>(
  (ref) => ref.watch(purchaseListProvider)?.ordered.length ?? 0,
);

/// « Commandé » (ergonomics lot 5): the articles ordered, waiting to be
/// received, grouped by order day. "Reçu" opens the reception on the line
/// itself; "Tout réceptionner" opens it on every line of an order, then a
/// single "Mettre en stock" puts them all in the stock.
class OrderedScreen extends ConsumerStatefulWidget {
  const OrderedScreen({super.key});

  @override
  ConsumerState<OrderedScreen> createState() => _OrderedScreenState();
}

class _OrderedScreenState extends ConsumerState<OrderedScreen> {
  /// The lines being received (their key) with their number of closed
  /// pots. One reception at a time: one line, or one order ([_orderDay]).
  final _receiving = <String, int>{};

  /// The order whose "Tout réceptionner" is open; null for one line.
  DateTime? _orderDay;

  PurchaseRepository get _repo => ref.read(purchaseRepositoryProvider);

  void _snack(String text, {VoidCallback? undo}) =>
      ScaffoldMessenger.of(context).showNotice(text, onUndo: undo);

  void _close() => setState(() {
    _receiving.clear();
    _orderDay = null;
  });

  /// "Reçu": on its own, or back into the reception of its order.
  void _receiveLine(PurchaseLine line, DateTime day) => setState(() {
    if (_orderDay != day) {
      _receiving.clear();
      _orderDay = null;
    }
    _receiving[line.key] = 1;
  });

  void _receiveOrder(OrderGroup order) => setState(() {
    _receiving
      ..clear()
      ..addAll({for (final l in order.lines) l.key: 1});
    _orderDay = order.day;
  });

  void _setPots(PurchaseLine line, int pots) =>
      setState(() => _receiving[line.key] = pots);

  /// "Retirer": not arrived, it stays ordered.
  void _leaveOut(PurchaseLine line) =>
      setState(() => _receiving.remove(line.key));

  /// "Mettre en stock": the lines being received, with their pots.
  Future<void> _store(List<PurchaseLine> lines) async {
    final received = [
      for (final l in lines)
        if (_receiving[l.key] case final pots?) (l, pots),
    ];
    if (received.isEmpty) return;
    final switched = received.any((r) => r.$1.swatchesToSwitch.isNotEmpty);
    await _repo.receiveAll(received);
    if (!mounted) return;
    _close();
    if (received case [(final line, _)] when line.sheet != null) {
      _snack('Planche ${line.title} en stock.');
    } else if (received case [(final line, final pots)]) {
      _snack(
        '${plural(pots, 'pot')} de ${line.title} en stock'
        '${switched ? ', à la place de ${line.insteadOf!.label} dans les palettes' : ''}.',
      );
    } else {
      _snack(
        '${plural(received.length, 'article')} en stock'
        '${switched ? ', équivalents choisis dans les palettes' : ''}.',
      );
    }
  }

  Future<void> _cancelOrder(PurchaseLine line) async {
    final mark = line.mark!;
    await _repo.cancelOrder(mark);
    if (!mounted) return;
    _snack(
      'Commande de ${line.title} annulée : retour dans la liste d’achats.',
      undo: () => _repo.restore(mark),
    );
  }

  @override
  Widget build(BuildContext context) {
    final list = ref.watch(purchaseListProvider);
    final ordered = list?.ordered ?? const <PurchaseLine>[];
    final orders = byOrderDay(ordered);
    // A line received elsewhere (stock screen) leaves the reception.
    final keys = {for (final l in ordered) l.key};
    _receiving.removeWhere((key, _) => !keys.contains(key));

    return SectionPage(
      title: 'Commandé',
      subtitle: list == null
          ? null
          : '${plural(ordered.length, 'article')} en attente de réception · '
                '${plural(orders.length, 'commande')}',
      child: list == null
          ? const Center(child: CircularProgressIndicator())
          : ordered.isEmpty
          ? Center(
              child: Text(
                'Rien en attente. « Commandé » sur une ligne de la liste '
                'd’achats la fait passer ici jusqu’à sa réception.',
                textAlign: TextAlign.center,
                style: TextStyle(color: context.nuancier.mutedText),
              ),
            )
          : ListView(
              children: [
                for (final (i, order) in orders.indexed)
                  ..._order(order, first: i == 0),
              ],
            ),
    );
  }

  List<Widget> _order(OrderGroup order, {required bool first}) {
    final open = _orderDay == order.day;
    final date = frenchDate(order.day).substring(0, 5);
    return [
      Padding(
        padding: EdgeInsets.only(
          top: first ? 0 : NuancierMetrics.gapL * 1.5,
          bottom: NuancierMetrics.gapS,
        ),
        child: Row(
          children: [
            Expanded(
              child: Text(
                'Commande du $date · ${plural(order.lines.length, 'article')}'
                    .toUpperCase(),
                style: Theme.of(context).textTheme.labelMedium?.copyWith(
                  color: context.nuancier.mutedText,
                  fontWeight: FontWeight.w600,
                  letterSpacing: 0.8,
                ),
              ),
            ),
            if (!open)
              UnderlineButton(
                label: 'Tout réceptionner',
                onPressed: () => _receiveOrder(order),
              ),
          ],
        ),
      ),
      for (final line in order.lines)
        Padding(
          padding: const EdgeInsets.only(bottom: NuancierMetrics.gapS),
          child: _card(line, order),
        ),
      if (open)
        Padding(
          padding: const EdgeInsets.only(top: NuancierMetrics.gapS),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.end,
            children: [
              UnderlineButton(label: 'Annuler', onPressed: _close),
              const SizedBox(width: NuancierMetrics.gapL * 1.5),
              SwatchButton(
                label: _receiving.isEmpty
                    ? 'Mettre en stock'
                    : 'Mettre en stock (${plural(_receiving.length, 'article')})',
                onPressed: _receiving.isEmpty
                    ? null
                    : () => _store(order.lines),
              ),
            ],
          ),
        ),
    ];
  }

  Widget _card(PurchaseLine line, OrderGroup order) {
    final paint = line.paint;
    final pots = _receiving[line.key];
    final inOrder = _orderDay == order.day;
    return PaintCard(
      key: ValueKey(line.key),
      paintColor: paint == null
          ? AppColors.background
          : Color(paint.paint.color),
      swatchIcon: lineIcon(line),
      brand: lineBrand(line),
      code: paint?.paint.code ?? line.title,
      name: lineDetails(line),
      statusTone: StatusTone.ordered,
      statusLabel: pots != null
          ? 'réception en cours'
          : 'commandé le ${frenchDate(line.mark!.orderedAt!).substring(0, 5)}',
      typeLabel: line.insteadOf != null ? 'équivalent' : null,
      selected: pots != null,
      dense: true,
      trailing: Padding(
        padding: const EdgeInsets.only(right: NuancierMetrics.gapL),
        child: pots == null
            ? _row([
                if (!inOrder)
                  UnderlineButton(
                    label: 'Annuler la commande',
                    onPressed: () => _cancelOrder(line),
                  ),
                UnderlineButton(
                  label: inOrder ? 'Remettre dans la réception' : 'Reçu',
                  icon: Icons.check,
                  onPressed: () => _receiveLine(line, order.day),
                ),
              ])
            : _row([
                // A decal sheet comes alone: no pots to count.
                if (line.sheet == null) ...[
                  Text(
                    'Pots fermés',
                    style: Theme.of(context).textTheme.bodySmall
                        ?.copyWith(color: context.nuancier.mutedText),
                  ),
                  NuancierCounter(
                    value: pots,
                    onDecrement: pots > 1
                        ? () => _setPots(line, pots - 1)
                        : null,
                    onIncrement: pots < 99
                        ? () => _setPots(line, pots + 1)
                        : null,
                    decrementLabel: 'Un pot de moins',
                    incrementLabel: 'Un pot de plus',
                  ),
                ],
                if (inOrder)
                  UnderlineButton(
                    label: 'Retirer',
                    onPressed: () => _leaveOut(line),
                  )
                else ...[
                  UnderlineButton(label: 'Annuler', onPressed: _close),
                  SwatchButton(
                    label: 'Mettre en stock',
                    onPressed: () => _store([line]),
                  ),
                ],
              ]),
      ),
    );
  }

  static Widget _row(List<Widget> children) => Row(
    mainAxisSize: MainAxisSize.min,
    children: [
      for (final (i, child) in children.indexed) ...[
        if (i > 0) const SizedBox(width: NuancierMetrics.gapL),
        child,
      ],
    ],
  );
}

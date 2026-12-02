import 'package:material_ui/material_ui.dart';

import '../theme/app_colors.dart';

/// A column of [ListTable]: fixed [width], or a share of the remaining space
/// when [width] is null.
class TableColumn {
  const TableColumn(this.label, {this.width});

  final String label;
  final double? width;
}

/// White card with a header row and tappable rows of 60 px, as on the Stock
/// screen (screen 9).
class ListTable extends StatelessWidget {
  const ListTable({
    super.key,
    required this.columns,
    required this.rowCount,
    required this.cellsOf,
    this.onRowTap,
    this.footer,
  });

  final List<TableColumn> columns;
  final int rowCount;

  /// Cells of row [index], one per column.
  final List<Widget> Function(int index) cellsOf;
  final void Function(int index)? onRowTap;

  /// Shown after the last row (hint or empty message).
  final Widget? footer;

  Widget _row(List<Widget> cells) {
    return Row(
      children: [
        for (var i = 0; i < columns.length; i++)
          if (columns[i].width case final width?)
            SizedBox(width: width, child: cells[i])
          else
            Expanded(child: cells[i]),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    final itemCount = rowCount + (footer == null ? 0 : 1);
    return Card(
      clipBehavior: Clip.antiAlias,
      child: Column(
        children: [
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
            decoration: const BoxDecoration(
              border: Border(bottom: BorderSide(color: AppColors.borderLight)),
            ),
            child: DefaultTextStyle.merge(
              style: const TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w600,
                color: AppColors.textSecondary,
              ),
              child: _row([for (final c in columns) Text(c.label)]),
            ),
          ),
          Expanded(
            child: ListView.builder(
              itemCount: itemCount,
              itemBuilder: (context, index) {
                if (index == rowCount) return footer!;
                return InkWell(
                  onTap: onRowTap == null ? null : () => onRowTap!(index),
                  child: Container(
                    height: 60,
                    padding: const EdgeInsets.symmetric(horizontal: 20),
                    decoration: const BoxDecoration(
                      border: Border(
                        bottom: BorderSide(color: Color(0xFFEFECE6)),
                      ),
                    ),
                    child: _row(cellsOf(index)),
                  ),
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}

/// Grey hint line at the end of a [ListTable].
class TableHint extends StatelessWidget {
  const TableHint(this.text, {super.key});

  final String text;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 20),
      child: Text(text, style: const TextStyle(color: AppColors.textSecondary)),
    );
  }
}

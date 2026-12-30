/// Tool « Notes » (lot 4): the stylus writes on the page, with the note tools
/// in a bar laid on it.
library;

import 'package:material_ui/material_ui.dart';

import '../../core/database/app_database.dart' show ManualPage;
import '../../core/theme/app_colors.dart';
import '../manual/annotations.dart' show Stroke;
import '../manual/manual_repository.dart';
import '../manual/notes.dart';
import 'step_view.dart';
import 'placement_tool.dart';

class NotesTool extends PlacementTool {
  NotesTool(super.host, {required this.palette});

  /// The colours of the manual stay in view while writing.
  final Widget Function(StepView view) palette;

  /// Pen, and the notes being written.
  NoteTool _pen = NoteTool.pen;
  Color _color = notePenColors.first;
  late final _notes = NotesEditor(ref.read(manualRepositoryProvider));

  @override
  String get label => 'Notes';

  @override
  IconData get hintIcon => Icons.edit_outlined;

  @override
  String hint(StepView view) =>
      'Le stylet écrit sur la page. Le doigt déplace et zoome.';

  @override
  Future<void> tapPage(StepView view, Offset point) async {}

  List<Stroke> strokesOf(ManualPage page) => _notes.strokesOf(page);

  NotesInput inputOf(ManualPage page) => NotesInput(
    tool: _pen,
    color: _color,
    onChanged: (strokes) => update(() => _notes.set(page, strokes)),
  );

  /// The note tools, laid on the page.
  Widget bar(ManualPage page) {
    return NotesToolbar(
      tool: _pen,
      color: _color,
      onTool: (tool) => update(() => _pen = tool),
      onColor: (color) => update(() {
        _color = color;
        if (_pen == NoteTool.eraser) _pen = NoteTool.pen;
      }),
      onUndo: _notes.canUndo(page)
          ? () => update(() => _notes.undo(page))
          : null,
    );
  }

  @override
  Widget panel(StepView view) {
    if (view.marking) return const SizedBox.shrink();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Padding(
          padding: const EdgeInsets.only(bottom: 8),
          child: Text(
            'Couleurs de la notice',
            style: Theme.of(context).textTheme.labelSmall
                ?.copyWith(color: AppColors.textSecondary),
          ),
        ),
        palette(view),
      ],
    );
  }
}

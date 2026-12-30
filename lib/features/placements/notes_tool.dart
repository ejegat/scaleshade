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
  NotesTool(
    super.host, {
    required this.palette,
    this.variantId,
    this.firstColours,
  });

  /// The variant whose own layer is written (brick 9b); null for the
  /// original's.
  final int? variantId;

  /// Pens proposed first: the colours of the part being shared out.
  final List<int> Function(StepView view)? firstColours;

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

  /// The layer written; null while the variant's notes load.
  NoteSheet? _sheetOf(ManualPage page) {
    final variantId = this.variantId;
    if (variantId == null) return NoteSheet.original(page);
    final notes = ref.watch(variantNotesProvider(variantId)).value;
    return notes == null
        ? null
        : NoteSheet.variant(page, variantId, notes[page.id]);
  }

  List<Stroke> strokesOf(ManualPage page) => switch (_sheetOf(page)) {
    final sheet? => _notes.strokesOf(sheet),
    null => const [],
  };

  NotesInput? inputOf(ManualPage page) => switch (_sheetOf(page)) {
    final sheet? => NotesInput(
      tool: _pen,
      color: _color,
      onChanged: (strokes) => update(() => _notes.set(sheet, strokes)),
    ),
    null => null,
  };

  /// The note tools, laid on the page.
  Widget bar(StepView view, ManualPage page) {
    final sheet = _sheetOf(page);
    return NotesToolbar(
      firstColors: [
        for (final c in firstColours?.call(view) ?? const []) Color(c),
      ],
      tool: _pen,
      color: _color,
      onTool: (tool) => update(() => _pen = tool),
      onColor: (color) => update(() {
        _color = color;
        if (_pen == NoteTool.eraser) _pen = NoteTool.pen;
      }),
      onUndo: sheet != null && _notes.canUndo(sheet)
          ? () => update(() => _notes.undo(sheet))
          : null,
    );
  }

  @override
  Widget panel(StepView view) {
    if (view.marking) return const SizedBox.shrink();
    // In a variant, the part being shared out stays there too.
    if (variantId != null) return palette(view);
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

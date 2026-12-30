/// What is left to share out in a variant (brick 9b): the parts, and the
/// marks without a part, of a colour that becomes several. Computed, in the
/// order of the guided pass: by step, parts then marks.
library;

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/database/app_database.dart' show ColourMark;
import '../palette/scheme.dart';
import '../placements/placement_repository.dart';
import '../steps/step_repository.dart';
import 'variant_data.dart';

/// A part or a mark, as the original has it.
sealed class ShareItem {
  const ShareItem();

  int get stepId;
  int get pageId;

  /// Its colours in the original.
  Iterable<int> get swatchIds;
}

class SharedPart extends ShareItem {
  const SharedPart(this.placed);

  final PlacedPart placed;

  @override
  int get stepId => placed.placement.stepId;
  @override
  int get pageId => placed.placement.pageId;
  @override
  Iterable<int> get swatchIds => placed.colours.map((c) => c.swatchId);

  @override
  bool operator ==(Object other) =>
      other is SharedPart && other.placed.placement.id == placed.placement.id;
  @override
  int get hashCode => placed.placement.id;
}

class SharedMark extends ShareItem {
  const SharedMark(this.mark);

  final ColourMark mark;

  @override
  int get stepId => mark.stepId;
  @override
  int get pageId => mark.pageId;
  @override
  Iterable<int> get swatchIds => [mark.swatchId];

  @override
  bool operator ==(Object other) =>
      other is SharedMark && other.mark.id == mark.id;
  @override
  int get hashCode => -mark.id;
}

class Sharing {
  const Sharing({required this.toShare, required this.toCheck});

  /// « À répartir ».
  final List<ShareItem> toShare;

  /// « À vérifier »: the original changed under the variant's own colours.
  final List<ShareItem> toCheck;

  /// How many are left for one colour of the original.
  int countOf(int swatchId) =>
      toShare.where((i) => i.swatchIds.contains(swatchId)).length;
}

/// [placed] and [marks] as in the original; [stepNumbers] orders them.
Sharing sharingOf(
  SchemeColours colours, {
  required List<PlacedPart> placed,
  required List<ColourMark> marks,
  required Map<int, int> stepNumbers,
}) {
  int byStep(ShareItem a, ShareItem b) =>
      (stepNumbers[a.stepId] ?? 0).compareTo(stepNumbers[b.stepId] ?? 0);
  int compare(ShareItem a, ShareItem b) {
    final step = byStep(a, b);
    if (step != 0) return step;
    return switch ((a, b)) {
      (SharedPart(placed: final a), SharedPart(placed: final b)) => () {
        final part = comparePartReferences(a.partLabel, b.partLabel);
        return part != 0 ? part : a.placement.id.compareTo(b.placement.id);
      }(),
      (SharedMark(mark: final a), SharedMark(mark: final b)) => a.id.compareTo(
        b.id,
      ),
      (SharedPart(), SharedMark()) => -1,
      (SharedMark(), SharedPart()) => 1,
    };
  }

  return Sharing(
    toShare: [
      for (final p in placed)
        if (colours.isToShare(p)) SharedPart(p),
      for (final m in marks)
        if (colours.isMarkToShare(m, placed)) SharedMark(m),
    ]..sort(compare),
    toCheck: [
      for (final p in placed)
        if (colours.isToCheck(p)) SharedPart(p),
    ]..sort(compare),
  );
}

/// Null while loading.
final sharingProvider = Provider.family<Sharing?, SchemeKey>((ref, key) {
  final colours = ref.watch(schemeProvider(key))?.colours;
  final placed = ref.watch(placedPartsProvider(key.kitId)).value;
  final marks = ref.watch(colourMarksProvider(key.kitId)).value;
  final steps = ref.watch(stepsProvider(key.kitId)).value;
  if (colours == null || placed == null || marks == null || steps == null) {
    return null;
  }
  return sharingOf(
    colours,
    placed: placed,
    marks: marks,
    stepNumbers: {for (final s in steps) s.step.id: s.step.number},
  );
});

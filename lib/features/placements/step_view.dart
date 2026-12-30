/// What the guided entry shows of the current step, for its tools.
library;

import '../../core/database/app_database.dart'
    show
        ColourMark,
        ColourTableRow,
        DecalSheet,
        Kit,
        ManualPage,
        PaletteSwatch,
        Part,
        Sprue,
        StepKind,
        StepLink,
        StepZone;
import '../steps/step_repository.dart';
import 'colour_selector_dialog.dart';
import 'decal_repository.dart';
import 'paint_timing.dart';
import 'placement_repository.dart';
import 'step_page_view.dart';
import '../variants/variant_data.dart' show SchemeColours;

/// What the screen shows of the current step, for the tap handlers.
class StepView {
  const StepView({
    required this.kit,
    required this.step,
    required this.zone,
    required this.page,
    required this.swatches,
    required this.looks,
    required this.paintNames,
    required this.parts,
    required this.marks,
    required this.rows,
    required this.sprues,
    required this.declared,
    required this.stepNumbers,
    required this.links,
    required this.decals,
    required this.allDecals,
    required this.sheets,
    required this.schemes,
    this.colours,
  });

  final Kit kit;
  final StepWithZones step;
  final StepZone zone;
  final ManualPage? page;

  /// Swatches of the scheme shown, by number.
  final List<PaletteSwatch> swatches;
  final Map<int, SwatchLook> looks;
  final Map<int, String> paintNames;

  /// Parts placed and colours marked at this step, every page.
  final List<PlacedPart> parts;
  final List<ColourMark> marks;
  final List<ColourTableRow> rows;
  final List<Sprue> sprues;
  final List<Part> declared;

  /// Number of every step of the kit, by id.
  final Map<int, int> stepNumbers;

  /// Step references of this step, every page (lot 7).
  final List<StepLink> links;

  /// Decals laid at this step, every page, and in the whole kit (brick 10).
  final List<PlacedDecal> decals;
  final List<PlacedDecal> allDecals;
  final List<DecalSheet> sheets;

  /// Schemes a decal can be laid for (« Tous » aside).
  final List<String> schemes;

  /// The variant whose colours are shown and touched up (brick 9); null
  /// when the original is entered.
  final SchemeColours? colours;

  int? get variantId => colours?.data?.id;

  /// Sheets the « Décal » tool lays: in a variant, those kept for it.
  List<DecalSheet> get layableSheets => variantId == null
      ? [
          for (final s in sheets)
            if (s.variantId == null) s,
        ]
      : [
          for (final s in sheets)
            if (s.variantId == variantId) s,
        ];

  /// A final marking (brick 10): decals only.
  bool get marking => step.step.kind == StepKind.marking;

  /// Number of the assembly step where a placement was laid, or null.
  int? stepNumberOfPlacement(int? placementId) {
    final placed = allDecals.where((d) => d.id == placementId).firstOrNull;
    return placed == null ? null : stepNumbers[placed.placement.stepId];
  }

  /// « posé ét. 5 » for a marker linked to a step placement; « pas posé »
  /// for a decal the variant leaves out.
  String? linkNote(PlacedDecal decal) {
    if (colours?.isHiddenDecal(decal) ?? false) return 'pas posé';
    if (!decal.linked) return null;
    final n = stepNumberOfPlacement(decal.linkedTo);
    return n == null ? 'relié' : 'posé ét. $n';
  }

  /// « ↩ 8 » of a reference, « ↩ ? » when its step is gone.
  String linkLabel(StepLink link) => '↩ ${stepNumbers[link.fromStepId] ?? '?'}';

  /// The steps a colour of this step can be painted after: this one, then
  /// the later ones (ergonomics lot 6).
  List<PaintStep> get paintSteps => [
    for (final MapEntry(:key, :value) in stepNumbers.entries)
      if (value >= step.step.number) (id: key, number: value),
  ]..sort((a, b) => a.number.compareTo(b.number));

  /// « après montage », « après ét. 6 », or null (painted before).
  String? afterNote(int? paintAfterStepId) => paintAfterNote(
    ownStepId: step.step.id,
    paintAfterStepId: paintAfterStepId,
    numberOf: (id) => stepNumbers[id],
  );

  /// Stored "paint after" step as the selector shows it: a step gone or
  /// earlier reads as this one.
  int? afterStep(int? paintAfterStepId) => effectivePaintAfter(
    ownStepId: step.step.id,
    paintAfterStepId: paintAfterStepId,
    numberOf: (id) => stepNumbers[id],
  );

  /// How many marks: in a variant, one of several colours comes once per
  /// colour in [marks].
  int get markCount => {for (final m in marks) m.id}.length;

  /// Whether every colour and mark of the step is painted after assembly
  /// (false when the step has none).
  bool get allAfter {
    final values = [
      for (final p in parts)
        for (final c in p.colours) c.paintAfterStepId,
      for (final m in marks) m.paintAfterStepId,
    ];
    return values.isNotEmpty && values.every((v) => v != null);
  }

  bool get hasColours =>
      marks.isNotEmpty || parts.any((p) => p.colours.isNotEmpty);

  /// Width / height of the page shown (A4 portrait when unknown).
  double get pageRatio {
    final w = page?.imageWidth ?? 0;
    final h = page?.imageHeight ?? 0;
    return (w > 0 && h > 0) ? w / h : 210 / 297;
  }

  bool get verified =>
      step.zones.isNotEmpty && step.zones.every((z) => z.isVerified);

  /// When a placed part's colours are painted, if not all before: one note
  /// when they share it, « 1 après montage » style otherwise.
  String? afterText(PlacedPart placed) {
    final notes = [
      for (final c in placed.colours) afterNote(c.paintAfterStepId),
    ];
    if (notes.every((n) => n == null)) return null;
    if (notes.toSet().length == 1) return notes.first;
    final after = notes.nonNulls.length;
    return '$after sur ${notes.length} après montage';
  }
}

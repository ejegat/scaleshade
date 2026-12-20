part of 'step_screen.dart';

/// The decals at the step screen (bricks 10c-1, lot 14): the final marking's
/// panel and « Marquage terminé », and the guard before finishing a step
/// whose decals are not all laid. Mixed into the screen's state.
mixin _StepMarking on ConsumerState<StepScreen> {
  /// Decals of the step not laid yet, nor dealt with when damaged: says so
  /// before finishing it. Returns whether to go on.
  Future<bool> _decalsLeftOk(List<PlacedDecal> decals) async {
    final left = [
      for (final d in decals)
        if (!d.linked && !d.done) d,
    ];
    if (left.isEmpty) return true;
    final go = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(
          left.length == 1
              ? 'Un décalque à poser'
              : '${left.length} décalques à poser',
        ),
        content: SizedBox(
          width: 420,
          child: Text(
            'Décalques ${frenchList([for (final d in left) d.number])} : '
            'pas encore posés (ou abîmés sans suite). Terminer quand même ?',
          ),
        ),
        actions: [
          UnderlineButton(
            label: 'Annuler',
            onPressed: () => Navigator.pop(context, false),
          ),
          SwatchButton(
            label: 'Terminer quand même',
            onPressed: () => Navigator.pop(context, true),
          ),
        ],
      ),
    );
    return go ?? false;
  }

  /// « Marquage terminé »: the final marking is done; back to the planning.
  Future<void> _finishMarking(
    StepWithZones step,
    List<PlacedDecal> decals,
  ) async {
    if (!await _decalsLeftOk(decals) || !mounted) return;
    final repository = ref.read(stepRepositoryProvider);
    await repository.setDone(step.step.id, true);
    if (!mounted) return;
    ScaffoldMessenger.of(context).showNotice(
      '${markingName(step.step.scheme)} terminé',
      onUndo: () => repository.setDone(step.step.id, false),
    );
  }

  /// The final marking: its decals only, those laid at a step greyed.
  Widget _markingPanel(
    StepWithZones step,
    DecalBlock decalBlock,
    List<PlacedDecal> decals,
  ) {
    final linked = decals.where((d) => d.linked).length;
    return Material(
      color: AppColors.surface,
      shape: const Border(left: BorderSide(color: AppColors.borderLight)),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Expanded(
            child: ListView(
              padding: const EdgeInsets.all(20),
              children: [
                Text(
                  'Après tout le montage et toute la peinture.'
                  '${linked == 0 ? '' : ' ${linked == 1 ? 'Un décalque déjà posé' : '$linked décalques déjà posés'} '
                            'à une étape, en grisé.'}',
                  style: const TextStyle(
                    fontSize: 13,
                    color: AppColors.textSecondary,
                  ),
                ),
                const SizedBox(height: 12),
                if (decals.isEmpty)
                  const Text(
                    'Aucun décalque posé sur cette page : outil « Décal » '
                    'de l’onglet Pastilles.',
                    style: TextStyle(color: AppColors.textSecondary),
                  )
                else
                  decalBlock,
              ],
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 8, 20, 20),
            child: step.step.isDone
                ? Align(
                    alignment: AlignmentDirectional.centerStart,
                    child: UnderlineButton(
                      onPressed: () => ref
                          .read(stepRepositoryProvider)
                          .setDone(step.step.id, false),
                      icon: Icons.check_circle,
                      label: 'Terminé · rouvrir le marquage',
                    ),
                  )
                : SwatchButton(
                    onPressed: () => _finishMarking(step, decals),
                    label: 'Marquage terminé',
                  ),
          ),
        ],
      ),
    );
  }
}

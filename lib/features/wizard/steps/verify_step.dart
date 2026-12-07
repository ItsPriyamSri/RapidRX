import 'package:material_ui/material_ui.dart';

import '../../../core/l10n/app_language.dart';
import '../../../core/l10n/app_strings.dart';
import '../../../core/l10n/l10n.dart';
import '../../../core/l10n/strings_flow.dart';
import '../../../core/l10n/strings_recording.dart';
import '../../../core/plain_language.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/widgets/choice_group.dart';
import '../../../domain/merge_engine.dart';
import '../../../domain/sig.dart';
import '../../../platform/dictation.dart';
import '../../recording/recording_feedback.dart';
import '../../recording/recording_sessions.dart';
import '../../visit/visit.dart';
import '../medicine_card.dart';
import '../wizard_controller.dart';
import '../wizard_models.dart';
import '../wizard_widgets.dart';
import 'takeaways_step.dart';

/// Verify: the draft schedule, one card per medicine, checked before anything
/// reaches the schedule.
///
/// **Doctor** or **Pharmacist** runs a checklist on every card — one tick per
/// point, or "not provided". **Me** confirms or fixes each card. Either way,
/// every name is matched against the bundled medicine list: a name heard or
/// read is never used as is (it is picked from the list, or kept as written
/// on purpose), and a red card stays red until a person picks a side.
class VerifyStep extends StatelessWidget {
  const VerifyStep({
    super.key,
    required this.controller,
    required this.dictation,
  });

  final VisitWizardController controller;
  final Dictation dictation;

  @override
  Widget build(BuildContext context) {
    final s = L10n.of(context);
    final c = controller;
    final rows = c.rows;
    return ListView(
      padding: const EdgeInsets.fromLTRB(20, 8, 20, 24),
      children: [
        _VerifierToggle(controller: c),
        const SizedBox(height: 16),
        StepIntro(c.checklist ? s.doctorCheckWhy : s.medicinesWhy),
        if (rows.isEmpty)
          InfoCard(text: s.nothingToCheck, icon: Icons.info_outline),
        for (var i = 0; i < rows.length; i++) ...[
          _NameMatch(controller: c, medicine: rows[i]),
          const SizedBox(height: 8),
          if (c.checklist) ...[
            _CheckCard(
              name: c.finalName(rows[i]),
              sig: c.finalSig(rows[i]),
              purpose: rows[i].purpose,
              checks: c.decisionOf(rows[i]).checks,
              done: c.decisionOf(rows[i]).checklistDone,
              onSet: (p, st) => c.setCheck(rows[i], p, st),
            ),
            const SizedBox(height: 8),
          ],
          MedicineCard(
            medicine: rows[i],
            decision: c.decisionOf(rows[i]),
            finalSig: c.finalSig(rows[i]),
            index: i,
            total: rows.length,
            canConfirm: c.canConfirm(rows[i]),
            onConfirm: () => c.confirm(rows[i]),
            onEdit: () => _edit(context, c, rows[i]),
            onPutBack: () => c.leaveOut(rows[i]),
          ),
          const SizedBox(height: 22),
        ],
        if (rows.isNotEmpty && !c.allDecided)
          Text(
            s.confirmAllFirst,
            textAlign: TextAlign.center,
            style: Theme.of(context).textTheme.bodySmall
                ?.copyWith(fontWeight: FontWeight.w600),
          ),
        const SizedBox(height: 16),
        _CaretakerNote(controller: c, dictation: dictation),
      ],
    );
  }
}

/// Where this card's name stands against the medicine list.
class _NameMatch extends StatelessWidget {
  const _NameMatch({required this.controller, required this.medicine});

  final VisitWizardController controller;
  final MergedMedicine medicine;

  @override
  Widget build(BuildContext context) {
    final s = L10n.of(context);
    final c = controller;
    final text = Theme.of(context).textTheme.bodySmall?.copyWith(fontSize: 17);
    final ref = c.refOf(medicine);
    if (c.db == null) return const SizedBox.shrink();
    if (ref != null) {
      return _line(
        Icons.verified_outlined,
        context.brand.success,
        Text(s.inMedicineList(ref.brand, ref.saltLine), style: text),
      );
    }
    if (c.decisionOf(medicine).keepAsWritten) {
      return _line(
        Icons.edit_note_rounded,
        context.colors.onSurfaceVariant,
        Text(s.keptAsWritten, style: text),
      );
    }
    final matches = c.matchesFor(medicine);
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: context.brand.warningContainer,
        borderRadius: BorderRadius.circular(AppTheme.radius),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            matches.isEmpty ? s.notInList : s.notInListPick,
            style: text?.copyWith(fontWeight: FontWeight.w700),
          ),
          const SizedBox(height: 8),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              for (final m in matches)
                ActionChip(
                  label: Text(
                    m.ref.generic
                        ? m.ref.brand
                        : '${m.ref.brand} · ${m.ref.saltLine}',
                    style: const TextStyle(fontSize: 17),
                  ),
                  shape: const StadiumBorder(),
                  backgroundColor: context.colors.surfaceContainerLowest,
                  onPressed: () => c.pickRef(medicine, m.ref),
                ),
              TextButton(
                onPressed: () => c.keepAsWritten(medicine),
                child: Text(s.keepAsWritten),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _line(IconData icon, Color color, Widget child) => Row(
    children: [
      Icon(icon, color: color, size: 22),
      const SizedBox(width: 8),
      Expanded(child: child),
    ],
  );
}

class _VerifierToggle extends StatelessWidget {
  const _VerifierToggle({required this.controller});

  final VisitWizardController controller;

  @override
  Widget build(BuildContext context) {
    final s = L10n.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(s.whoVerifies, style: Theme.of(context).textTheme.titleMedium),
        const SizedBox(height: 8),
        ChoiceGroup<Verifier>(
          options: const [Verifier.doctor, Verifier.pharmacist, Verifier.me],
          label: (v) => switch (v) {
            Verifier.doctor => s.verifierDoctor,
            Verifier.pharmacist => s.verifierPharmacist,
            Verifier.me => s.verifierMe,
          },
          selected: controller.verifier,
          onChanged: controller.setVerifier,
        ),
      ],
    );
  }
}

class _CheckCard extends StatelessWidget {
  const _CheckCard({
    required this.name,
    required this.sig,
    required this.purpose,
    required this.checks,
    required this.done,
    required this.onSet,
  });

  final String name;
  final Sig sig;
  final String? purpose;
  final Map<CheckPoint, CheckState> checks;
  final bool done;
  final void Function(CheckPoint, CheckState) onSet;

  @override
  Widget build(BuildContext context) {
    final s = L10n.of(context);
    final text = Theme.of(context).textTheme;
    final left = checks.values.where((c) => c == CheckState.unchecked).length;
    return ToneCard(
      fill: done
          ? context.brand.successContainer
          : context.colors.surfaceContainerLowest,
      border: done
          ? context.brand.success
          : left > 0
          ? context.brand.warning
          : context.colors.outlineVariant,
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Expanded(child: Text(s.checklistWhy, style: text.bodySmall)),
              Pill(
                done ? s.verified : s.pointsLeft(left),
                tone: done ? PillTone.green : PillTone.warn,
              ),
            ],
          ),
          const SizedBox(height: 6),
          for (final p in CheckPoint.values)
            _PointRow(
              label: _label(p, s),
              value: _value(p, s),
              state: checks[p]!,
              onSet: (st) => onSet(p, st),
            ),
        ],
      ),
    );
  }

  String _label(CheckPoint p, AppStrings s) => switch (p) {
    CheckPoint.name => s.pointName,
    CheckPoint.dose => s.pointDose,
    CheckPoint.timing => s.pointTiming,
    CheckPoint.food => s.pointFood,
    CheckPoint.duration => s.pointDuration,
    CheckPoint.purpose => s.pointPurpose,
  };

  /// What the phone heard for this point — or that nothing was heard.
  String _value(CheckPoint p, AppStrings s) {
    return switch (p) {
      CheckPoint.name => name,
      CheckPoint.dose =>
        sig.unitsPerDose == 1
            ? s.oneTablet
            : sig.unitsPerDose == .5
            ? s.halfTablet
            : s.tablets(sig.unitsPerDose.round()),
      CheckPoint.timing =>
        sig.hasTiming
            ? PlainLanguage.describe(
                Sig(slots: sig.slots, sos: sig.sos, stat: sig.stat),
                s,
                withUnits: false,
              )
            : s.notMentioned,
      CheckPoint.food => switch (sig.food) {
        FoodTiming.before => s.beforeFood,
        FoodTiming.after => s.afterFood,
        FoodTiming.unspecified => s.notMentioned,
      },
      CheckPoint.duration => [
        if (sig.everyNDays != null) s.everyNDays(sig.everyNDays!),
        if (sig.durationDays != null) s.forDays(sig.durationDays!),
      ].join(' · ').ifEmpty(s.notMentioned),
      CheckPoint.purpose => purpose ?? s.notMentioned,
    };
  }
}

extension on String {
  String ifEmpty(String other) => isEmpty ? other : this;
}

class _PointRow extends StatelessWidget {
  const _PointRow({
    required this.label,
    required this.value,
    required this.state,
    required this.onSet,
  });

  final String label;
  final String value;
  final CheckState state;
  final ValueChanged<CheckState> onSet;

  @override
  Widget build(BuildContext context) {
    final s = L10n.of(context);
    final confirmed = state == CheckState.confirmed;
    final absent = state == CheckState.notProvided;
    return InkWell(
      onTap: () =>
          onSet(confirmed ? CheckState.unchecked : CheckState.confirmed),
      borderRadius: BorderRadius.circular(12),
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 4),
        child: Row(
          children: [
            Checkbox(
              value: confirmed,
              activeColor: context.brand.success,
              onChanged: (_) => onSet(
                confirmed ? CheckState.unchecked : CheckState.confirmed,
              ),
            ),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    label,
                    style: TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w600,
                      color: context.colors.onSurfaceVariant,
                    ),
                  ),
                  Text(
                    value,
                    style: TextStyle(
                      fontSize: 18,
                      color: absent
                          ? context.colors.onSurfaceVariant
                          : context.colors.onSurface,
                      decoration: absent ? TextDecoration.lineThrough : null,
                    ),
                  ),
                ],
              ),
            ),
            Pill(
              s.notProvided,
              tone: absent ? PillTone.strong : PillTone.neutral,
              onTap: () =>
                  onSet(absent ? CheckState.unchecked : CheckState.notProvided),
            ),
          ],
        ),
      ),
    );
  }
}

/// A note for the caretaker, with how much it matters. Dictation fills the
/// box; the priority is a colour and a word.
class _CaretakerNote extends StatefulWidget {
  const _CaretakerNote({required this.controller, required this.dictation});

  final VisitWizardController controller;
  final Dictation dictation;

  @override
  State<_CaretakerNote> createState() => _CaretakerNoteState();
}

class _CaretakerNoteState extends State<_CaretakerNote> {
  late final _text = TextEditingController(
    text: widget.controller.visit.caretakerNote,
  );
  late final _speech = DictationSession(
    dictation: widget.dictation,
    read: () => _text.text,
    write: (text) {
      _text.text = text;
      widget.controller.setCaretakerNote(text);
    },
  );

  @override
  void dispose() {
    _speech.dispose();
    _text.dispose();
    super.dispose();
  }

  Future<void> _dictate() async {
    if (_speech.listening) return _speech.stop();
    await _listen(_speech.start);
  }

  Future<void> _listen(Future<bool> Function(AppLanguage) how) async {
    final s = L10n.of(context);
    final messenger = ScaffoldMessenger.of(context);
    if (!await how(L10n.languageOf(context))) {
      messenger.showSnackBar(SnackBar(content: Text(s.dictationUnavailable)));
    }
  }

  @override
  Widget build(BuildContext context) {
    final s = L10n.of(context);
    final c = widget.controller;
    Widget chip(NotePriority p, String label, Color color, Color soft) {
      final on = c.visit.notePriority == p;
      return Expanded(
        child: Semantics(
          selected: on,
          button: true,
          child: Material(
            color: on ? color : soft,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(14),
              side: BorderSide(color: color, width: 2),
            ),
            clipBehavior: Clip.antiAlias,
            child: InkWell(
              onTap: () => c.setNotePriority(p),
              child: SizedBox(
                height: 56,
                child: Center(
                  child: Text(
                    label,
                    style: TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.w700,
                      color: on ? Colors.white : color,
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      );
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(
          s.caretakerNoteTitle,
          style: Theme.of(context).textTheme.titleLarge,
        ),
        const SizedBox(height: 8),
        TextField(
          controller: _text,
          minLines: 2,
          maxLines: 5,
          style: const TextStyle(fontSize: 20),
          onChanged: c.setCaretakerNote,
          decoration: InputDecoration(
            hintText: s.caretakerNoteHint,
            suffixIcon: ListenableBuilder(
              listenable: _speech.recorder,
              builder: (context, _) => IconButton(
                tooltip: s.speak,
                icon: Icon(
                  _speech.listening
                      ? Icons.stop_circle_rounded
                      : Icons.mic_rounded,
                  color: _speech.listening
                      ? context.colors.error
                      : context.colors.onSurfaceVariant,
                  size: 30,
                ),
                onPressed: _dictate,
              ),
            ),
          ),
        ),
        RecordingFeedback(
          controller: _speech.recorder,
          liveLabel: s.listeningLive,
          onRedo: () => _listen(_speech.redo),
          onDelete: _speech.delete,
          onRetry: () => _listen(_speech.retry),
        ),
        const SizedBox(height: 12),
        Text(s.priority, style: Theme.of(context).textTheme.titleMedium),
        const SizedBox(height: 8),
        Row(
          children: [
            chip(
              NotePriority.low,
              s.priorityLow,
              context.brand.success,
              context.brand.successContainer,
            ),
            const SizedBox(width: 8),
            chip(
              NotePriority.medium,
              s.priorityMedium,
              context.brand.warning,
              context.brand.warningContainer,
            ),
            const SizedBox(width: 8),
            chip(
              NotePriority.high,
              s.priorityHigh,
              context.colors.error,
              context.colors.errorContainer,
            ),
          ],
        ),
      ],
    );
  }
}

Future<void> _edit(
  BuildContext context,
  VisitWizardController controller,
  MergedMedicine m,
) async {
  final s = L10n.of(context);
  final sides = {for (final c in m.conflicts) ...c.sides}.toList();

  final action = await showModalBottomSheet<String>(
    context: context,
    isScrollControlled: true,
    backgroundColor: context.colors.surface,
    showDragHandle: true,
    builder: (sheet) => SafeArea(
      child: ConstrainedBox(
        constraints: BoxConstraints(
          maxHeight: MediaQuery.sizeOf(sheet).height * .85,
        ),
        child: ListView(
          shrinkWrap: true,
          padding: AppTheme.pagePadding,
          children: [
            Text(
              PlainLanguage.displayName(m),
              style: Theme.of(sheet).textTheme.headlineMedium,
            ),
            if (sides.isNotEmpty) ...[
              const SizedBox(height: 8),
              Text(s.chooseOne, style: Theme.of(sheet).textTheme.titleLarge),
              const SizedBox(height: 10),
              for (var i = 0; i < sides.length; i++) ...[
                ToneCard(
                  fill: sheet.colors.surfaceContainerLowest,
                  border: sheet.colors.outlineVariant,
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Text(
                        '${PlainLanguage.sourceLabel(sides[i].source, s)}: '
                        '“${sides[i].raw}”',
                        style: const TextStyle(fontSize: 18),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        PlainLanguage.describe(sides[i].sig, s),
                        style: Theme.of(sheet).textTheme.bodySmall,
                      ),
                      const SizedBox(height: 10),
                      FilledButton(
                        onPressed: () => Navigator.pop(sheet, 'side:$i'),
                        child: Text(s.keepThis),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 12),
              ],
            ],
            const SizedBox(height: 8),
            OutlinedButton.icon(
              icon: const Icon(Icons.edit_outlined),
              label: Text(s.edit),
              onPressed: () => Navigator.pop(sheet, 'edit'),
            ),
            const SizedBox(height: 12),
            OutlinedButton.icon(
              style: OutlinedButton.styleFrom(
                foregroundColor: context.colors.error,
                side: BorderSide(color: context.colors.error, width: 2),
              ),
              icon: const Icon(Icons.remove_circle_outline),
              label: Text(s.leaveOut),
              onPressed: () => Navigator.pop(sheet, 'out'),
            ),
          ],
        ),
      ),
    ),
  );
  if (action == null || !context.mounted) return;

  if (action.startsWith('side:')) {
    controller.choose(m, sides[int.parse(action.substring(5))]);
  } else if (action == 'out') {
    controller.leaveOut(m);
  } else if (action == 'edit') {
    final result = await showEditMedicineSheet(
      context,
      name: controller.finalName(m),
      instruction: PlainLanguage.describe(controller.finalSig(m), english),
    );
    if (result != null) controller.editRow(m, result.$1, result.$2);
  }
}

import 'package:material_ui/material_ui.dart';

import '../../core/l10n/l10n.dart';
import '../../core/plain_language.dart';
import '../../core/theme/app_theme.dart';
import '../../core/voice/voice_guide.dart';
import '../../domain/mention.dart';
import '../../domain/merge_engine.dart';
import '../../domain/sig.dart';
import 'wizard_models.dart';
import 'wizard_widgets.dart';

/// One medicine, with the evidence behind it — not a claim.
///
/// Every source that mentioned it is quoted in its own words. A red card shows
/// each conflicting reading side by side and cannot be confirmed until a
/// person picks one.
class MedicineCard extends StatelessWidget {
  const MedicineCard({
    super.key,
    required this.medicine,
    required this.decision,
    required this.finalSig,
    required this.index,
    required this.total,
    required this.onConfirm,
    required this.onEdit,
    required this.onPutBack,
    this.canConfirm = true,
    this.verdict,
    this.status,
    this.notes = const [],
    this.outLabel,
  });

  final MergedMedicine medicine;
  final MedicineDecision decision;
  final Sig finalSig;
  final int index;
  final int total;
  final bool canConfirm;
  final VoidCallback onConfirm;
  final VoidCallback onEdit;
  final VoidCallback onPutBack;

  /// The card's colour when a pharmacy question is still open on it — red,
  /// whatever the sources agreed. Defaults to the merge's verdict.
  final Verdict? verdict;

  /// The line under the name, when something more pressing than the merge's
  /// own status needs saying.
  final String? status;

  /// The pharmacy questions on this medicine, each with where it stands.
  final List<Widget> notes;

  /// Instead of "Left out", when an answer folded this row into another.
  final String? outLabel;

  (Color, Color, Color) _tone(BuildContext context) =>
      switch (verdict ?? medicine.verdict) {
        Verdict.green => (
          context.brand.successContainer,
          context.brand.success,
          context.brand.success,
        ),
        Verdict.amber => (
          context.brand.warningContainer,
          context.brand.warning,
          context.brand.warning,
        ),
        Verdict.red => (
          context.colors.errorContainer,
          context.colors.error,
          context.colors.error,
        ),
      };

  @override
  Widget build(BuildContext context) {
    final s = L10n.of(context);
    final text = Theme.of(context).textTheme;
    final (fill, border, accent) = _tone(context);
    final name =
        decision.editedName ??
        decision.identity?.name ??
        PlainLanguage.displayName(medicine);

    final scheme = Theme.of(context).colorScheme;
    if (decision.leftOut) {
      return ToneCard(
        fill: scheme.surface,
        border: scheme.outlineVariant,
        child: Row(
          children: [
            Expanded(
              child: Text(
                outLabel ?? '$name — ${s.leftOut}',
                style: text.titleMedium?.copyWith(
                  color: context.colors.onSurfaceVariant,
                  decoration: TextDecoration.lineThrough,
                ),
              ),
            ),
            TextButton(onPressed: onPutBack, child: Text(s.putBack)),
          ],
        ),
      );
    }

    final plain = PlainLanguage.describe(finalSig, s);
    final red = (verdict ?? medicine.verdict) == Verdict.red;
    return ToneCard(
      // A conflict tints the whole card; otherwise the chip carries status.
      fill: red ? context.colors.errorContainer : scheme.surfaceContainerLowest,
      border: red ? border : scheme.outlineVariant,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: Text(
                  name,
                  style: text.headlineMedium?.copyWith(fontSize: 26),
                ),
              ),
              Text(
                '${index + 1} / $total',
                style: text.labelMedium?.copyWith(fontSize: 16),
              ),
            ],
          ),
          const SizedBox(height: 6),
          Container(
            padding: const EdgeInsets.fromLTRB(10, 6, 14, 6),
            decoration: BoxDecoration(
              color: fill,
              borderRadius: BorderRadius.circular(20),
              border: Border.all(color: border.withValues(alpha: .5)),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(
                  (verdict ?? medicine.verdict) == Verdict.green
                      ? Icons.verified_outlined
                      : Icons.info_outline,
                  size: 18,
                  color: accent,
                ),
                const SizedBox(width: 6),
                Flexible(
                  child: Text(
                    status ?? PlainLanguage.status(medicine, s),
                    style: TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.w700,
                      color: accent,
                    ),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 10),
          for (final m in medicine.evidence) _EvidenceRow(mention: m),
          ...notes,
          const Padding(
            padding: EdgeInsets.symmetric(vertical: 10),
            child: Divider(),
          ),
          Row(
            children: [
              Expanded(
                child: Text(
                  plain,
                  style: text.bodyMedium?.copyWith(
                    color: scheme.onSurfaceVariant,
                  ),
                ),
              ),
              IconButton(
                tooltip: plain,
                icon: const Icon(Icons.volume_up_rounded),
                onPressed: () => VoiceScope.maybeOf(context)
                    ?.speak(this, '$name. $plain', L10n.languageOf(context)),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Row(
            children: [
              Expanded(
                flex: 3,
                child: FilledButton.icon(
                  style: FilledButton.styleFrom(
                    minimumSize: const Size.fromHeight(56),
                    backgroundColor: decision.confirmed
                        ? context.brand.success
                        : scheme.primary,
                  ),
                  icon: Icon(
                    decision.confirmed
                        ? Icons.check_rounded
                        : Icons.check_box_outline_blank_rounded,
                  ),
                  label: Text(decision.confirmed ? s.confirmed : s.confirm),
                  onPressed: canConfirm ? onConfirm : onEdit,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                flex: 2,
                child: FilledButton.tonalIcon(
                  style: FilledButton.styleFrom(
                    minimumSize: const Size.fromHeight(56),
                  ),
                  icon: const Icon(Icons.edit_outlined),
                  label: Text(s.edit),
                  onPressed: onEdit,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _EvidenceRow extends StatelessWidget {
  const _EvidenceRow({required this.mention});

  final Mention mention;

  @override
  Widget build(BuildContext context) {
    final s = L10n.of(context);
    return Padding(
      padding: const EdgeInsets.only(bottom: 6),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 78,
            child: Text(
              '${PlainLanguage.sourceLabel(mention.source, s)}:',
              style: TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.w600,
                color: context.colors.onSurfaceVariant,
              ),
            ),
          ),
          Expanded(
            child: Text(
              '“${mention.raw}”',
              style: const TextStyle(fontSize: 16, height: 1.3),
            ),
          ),
          const SizedBox(width: 6),
          Icon(
            mention.readOnline ? Icons.cloud_outlined : Icons.check_rounded,
            size: 18,
            color: mention.readOnline
                ? context.colors.onSurfaceVariant
                : context.brand.success,
          ),
        ],
      ),
    );
  }
}

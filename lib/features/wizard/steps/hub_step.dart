import 'package:material_ui/material_ui.dart';

import '../../../core/feedback/haptics.dart';
import '../../../core/l10n/app_strings.dart';
import '../../../core/l10n/l10n.dart';
import '../../../core/l10n/strings_flow.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/widgets/step_progress.dart';
import '../wizard_controller.dart';
import '../wizard_models.dart';

/// The four inputs, stacked. Any order; any two unlock Next.
///
/// Prescription and bill both say *which* medicines; a printed prescription
/// and either explanation also say *when*. So none is mandatory, and the
/// order is the order things happen at the clinic and the counter.
class HubStep extends StatelessWidget {
  const HubStep({super.key, required this.controller, required this.onOpen});

  final VisitWizardController controller;
  final void Function(InputKind) onOpen;

  @override
  Widget build(BuildContext context) {
    final s = L10n.of(context);
    final text = Theme.of(context).textTheme;
    final left = 2 - controller.inputsDone;
    return ListView(
      padding: const EdgeInsets.fromLTRB(20, 4, 20, 24),
      children: [
        Text(s.hubIntro, style: text.bodySmall?.copyWith(fontSize: 19)),
        const SizedBox(height: 18),
        for (final k in InputKind.values) ...[
          InputTile(
            kind: k,
            state: controller.stateOf(k),
            found: controller.stateOf(k) == InputState.done
                ? controller.foundBy(k)
                : 0,
            onTap: Haptics.on(() => onOpen(k)),
          ),
          const SizedBox(height: 12),
        ],
        const SizedBox(height: 6),
        _Readiness(
          text: left > 0 ? s.hubNeedMore(left) : s.hubReady,
          ready: left <= 0,
          done: controller.inputsDone,
        ),
      ],
    );
  }
}

class InputTile extends StatelessWidget {
  const InputTile({
    super.key,
    required this.kind,
    required this.state,
    required this.found,
    required this.onTap,
  });

  final InputKind kind;
  final InputState state;
  final int found;
  final VoidCallback? onTap;

  static IconData _icon(InputKind k) => switch (k) {
    InputKind.prescription => Icons.description_outlined,
    InputKind.doctor => Icons.record_voice_over_outlined,
    InputKind.bill => Icons.receipt_long_outlined,
    InputKind.pharmacist => Icons.local_pharmacy_outlined,
  };

  static String title(InputKind k, AppStrings s) => switch (k) {
    InputKind.prescription => s.tilePrescription,
    InputKind.doctor => s.tileDoctor,
    InputKind.bill => s.tileBill,
    InputKind.pharmacist => s.tilePharmacist,
  };

  static String _hint(InputKind k, AppStrings s) => switch (k) {
    InputKind.prescription => s.hintPrescription,
    InputKind.doctor => s.hintDoctor,
    InputKind.bill => s.hintBill,
    InputKind.pharmacist => s.hintPharmacist,
  };

  @override
  Widget build(BuildContext context) {
    final s = L10n.of(context);
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final done = state == InputState.done;
    final skipped = state == InputState.skippedHandwritten;
    final subtitle = done
        ? s.tileFound(found)
        : skipped
        ? s.tileHandwritten
        : _hint(kind, s);
    final (Color bg, Color fg, Color sub) = done
        ? (
            scheme.primaryContainer,
            scheme.onPrimaryContainer,
            scheme.onPrimaryContainer,
          )
        : (
            scheme.surfaceContainerLow,
            scheme.onSurface,
            scheme.onSurfaceVariant,
          );

    return Semantics(
      button: true,
      label: '${title(kind, s)}. $subtitle',
      excludeSemantics: true,
      child: Material(
        color: bg,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppTheme.cardRadius),
          side: skipped
              ? BorderSide(color: scheme.outline, width: 1.5)
              : BorderSide.none,
        ),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onTap,
          child: ConstrainedBox(
            constraints: const BoxConstraints(minHeight: 96),
            child: Padding(
              padding: const EdgeInsets.fromLTRB(16, 14, 14, 14),
              child: Row(
                children: [
                  Container(
                    width: 56,
                    height: 56,
                    decoration: BoxDecoration(
                      color: done ? scheme.primary : scheme.secondaryContainer,
                      borderRadius: BorderRadius.circular(18),
                    ),
                    child: Icon(
                      done
                          ? Icons.check_rounded
                          : skipped
                          ? Icons.draw_outlined
                          : _icon(kind),
                      size: 30,
                      color: done
                          ? scheme.onPrimary
                          : scheme.onSecondaryContainer,
                    ),
                  ),
                  const SizedBox(width: 16),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          title(kind, s),
                          style: theme.textTheme.titleMedium?.copyWith(
                            fontWeight: FontWeight.w700,
                            color: fg,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          subtitle,
                          style: theme.textTheme.bodySmall?.copyWith(
                            fontSize: 17,
                            color: sub,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 8),
                  Icon(
                    done ? Icons.edit_outlined : Icons.chevron_right_rounded,
                    size: 28,
                    color: sub,
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _Readiness extends StatelessWidget {
  const _Readiness({
    required this.text,
    required this.ready,
    required this.done,
  });

  final String text;
  final bool ready;
  final int done;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final color = ready ? context.brand.success : scheme.onSurfaceVariant;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        StepProgress(value: done / 2, label: text),
        const SizedBox(height: 12),
        Row(
          children: [
            Icon(
              ready ? Icons.task_alt_rounded : Icons.info_outline_rounded,
              color: color,
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Text(
                text,
                style: Theme.of(context).textTheme.bodySmall?.copyWith(
                  fontSize: 18,
                  fontWeight: FontWeight.w600,
                  color: color,
                ),
              ),
            ),
          ],
        ),
      ],
    );
  }
}

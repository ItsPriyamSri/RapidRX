import 'package:material_3_expressive/material_3_expressive.dart';
import 'package:material_ui/material_ui.dart'
    hide CornerRounding, RoundedPolygon;

import '../../core/app_state.dart';
import '../../core/l10n/l10n.dart';
import '../../core/l10n/strings_flow.dart';
import '../../core/plain_language.dart';
import '../../core/theme/app_theme.dart';
import '../../domain/dose_clock.dart';
import '../../domain/sig.dart';

/// The patient's own clock time for each slot in use. Reminders ring then.
class SlotTimesCard extends StatefulWidget {
  const SlotTimesCard({super.key, required this.slots, this.onChanged});

  final Iterable<DoseSlot> slots;

  /// After a time changed — re-sync the alarms.
  final VoidCallback? onChanged;

  static String format((int, int) t) =>
      '${t.$1.toString().padLeft(2, '0')}:${t.$2.toString().padLeft(2, '0')}';

  @override
  State<SlotTimesCard> createState() => _SlotTimesCardState();
}

class _SlotTimesCardState extends State<SlotTimesCard> {
  Future<void> _pick(DoseSlot slot) async {
    final (h, m) = DoseClock.times[slot]!;
    final picked = await M3ETimePicker.show(
      context,
      initialTime: M3ETime(hour: h, minute: m),
    );
    if (picked == null || !mounted) return;
    setState(() => DoseClock.times[slot] = (picked.hour, picked.minute));
    await AppScope.maybeOf(context)?.prefs
        .setSlotTimes(DoseClock.encode(DoseClock.times));
    widget.onChanged?.call();
  }

  @override
  Widget build(BuildContext context) {
    final s = L10n.of(context);
    final text = Theme.of(context).textTheme;
    final slots = DoseSlot.values.where(widget.slots.contains).toList();
    if (slots.isEmpty) return const SizedBox.shrink();
    return Container(
      padding: const EdgeInsets.fromLTRB(18, 16, 18, 10),
      decoration: BoxDecoration(
        color: context.colors.secondaryContainer,
        borderRadius: BorderRadius.circular(AppTheme.cardRadius),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(s.yourTimes, style: text.titleLarge),
          const SizedBox(height: 2),
          Text(s.yourTimesWhy, style: text.bodySmall?.copyWith(fontSize: 17)),
          const SizedBox(height: 8),
          for (final slot in slots)
            InkWell(
              borderRadius: BorderRadius.circular(16),
              onTap: () => _pick(slot),
              child: ConstrainedBox(
                constraints: const BoxConstraints(
                  minHeight: AppTheme.tapTarget,
                ),
                child: Row(
                  children: [
                    Expanded(
                      child: Text(
                        PlainLanguage.slot(slot, s),
                        style: text.bodyLarge,
                      ),
                    ),
                    Text(
                      SlotTimesCard.format(DoseClock.times[slot]!),
                      style: text.headlineMedium?.copyWith(
                        color: context.colors.onSecondaryContainer,
                      ),
                    ),
                    const SizedBox(width: 8),
                    Icon(
                      Icons.schedule_rounded,
                      color: context.colors.onSurfaceVariant,
                    ),
                  ],
                ),
              ),
            ),
        ],
      ),
    );
  }
}

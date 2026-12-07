import 'package:material_ui/material_ui.dart';

import '../../core/l10n/l10n.dart';
import '../../core/theme/app_theme.dart';
import 'dose_log_store.dart';

/// The month at a glance: green taken, red missed, hollow still to come,
/// faint for a day with nothing due.
class MonthCalendar extends StatelessWidget {
  const MonthCalendar({super.key, required this.month, required this.markOf});

  /// Any day in the month to show.
  final DateTime month;
  final DayMark Function(DateTime day) markOf;

  @override
  Widget build(BuildContext context) {
    final s = L10n.of(context);
    final days = DateUtils.getDaysInMonth(month.year, month.month);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Container(
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            color: context.colors.surfaceContainerLowest,
            borderRadius: BorderRadius.circular(AppTheme.radius),
            border: Border.all(color: context.colors.outlineVariant, width: 2),
          ),
          child: LayoutBuilder(
            builder: (context, box) {
              const perRow = 10;
              final cell = box.maxWidth / perRow;
              return Wrap(
                children: [
                  for (var d = 1; d <= days; d++)
                    SizedBox(
                      width: cell,
                      height: cell,
                      child: Center(
                        child: _Day(
                          day: d,
                          mark: markOf(DateTime(month.year, month.month, d)),
                          size: cell * .72,
                        ),
                      ),
                    ),
                ],
              );
            },
          ),
        ),
        const SizedBox(height: 10),
        Wrap(
          spacing: 16,
          runSpacing: 6,
          children: [
            _Legend(color: context.brand.success, label: s.legendTaken),
            _Legend(color: context.colors.error, label: s.legendMissed),
            _Legend(
              color: context.colors.surfaceContainerLowest,
              border: context.colors.outlineVariant,
              label: s.legendNothingDue,
            ),
          ],
        ),
      ],
    );
  }
}

class _Day extends StatelessWidget {
  const _Day({required this.day, required this.mark, required this.size});

  final int day;
  final DayMark mark;
  final double size;

  @override
  Widget build(BuildContext context) {
    final (fill, border, ink) = switch (mark) {
      DayMark.taken => (
        context.brand.success,
        context.brand.success,
        Colors.white,
      ),
      DayMark.missed => (
        context.colors.error,
        context.colors.error,
        context.colors.onError,
      ),
      DayMark.pending => (
        context.colors.surfaceContainerLowest,
        context.colors.primaryContainer,
        context.colors.onSurface,
      ),
      DayMark.nothingDue => (
        context.colors.surfaceContainerLowest,
        context.colors.outlineVariant,
        context.colors.onSurfaceVariant,
      ),
    };
    return Container(
      width: size,
      height: size,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        color: fill,
        shape: BoxShape.circle,
        border: Border.all(color: border, width: 2),
      ),
      child: Text(
        '$day',
        style: TextStyle(
          fontSize: size * .42,
          fontWeight: FontWeight.w600,
          color: ink,
        ),
      ),
    );
  }
}

class _Legend extends StatelessWidget {
  const _Legend({required this.color, required this.label, this.border});

  final Color color;
  final Color? border;
  final String label;

  @override
  Widget build(BuildContext context) => Row(
    mainAxisSize: MainAxisSize.min,
    children: [
      Container(
        width: 14,
        height: 14,
        decoration: BoxDecoration(
          color: color,
          shape: BoxShape.circle,
          border: Border.all(color: border ?? color, width: 2),
        ),
      ),
      const SizedBox(width: 6),
      Text(
        label,
        style: TextStyle(
          fontSize: 15,
          fontWeight: FontWeight.w600,
          color: context.colors.onSurfaceVariant,
        ),
      ),
    ],
  );
}

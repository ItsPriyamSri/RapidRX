import 'package:material_ui/material_ui.dart';

import '../../features/doses/dose_log_store.dart';
import '../l10n/app_language.dart';
import '../l10n/l10n.dart';
import '../theme/app_theme.dart';

/// Monday to Sunday of this week: ✓ taken, ✗ missed, ● today still open.
class WeekStrip extends StatelessWidget {
  const WeekStrip({super.key, required this.now, required this.markOf});

  final DateTime now;
  final DayMark Function(DateTime day) markOf;

  static const _en = ['M', 'T', 'W', 'T', 'F', 'S', 'S'];
  static const _hi = ['सो', 'मं', 'बु', 'गु', 'शु', 'श', 'र'];

  @override
  Widget build(BuildContext context) {
    final s = L10n.of(context);
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final hindi = L10n.languageOf(context) == AppLanguage.hi;
    final today = DateTime(now.year, now.month, now.day);
    final monday = today.subtract(Duration(days: today.weekday - 1));

    return Row(
      children: [
        for (var i = 0; i < 7; i++)
          Expanded(
            child: Builder(
              builder: (context) {
                final day = monday.add(Duration(days: i));
                final isToday = day == today;
                final future = day.isAfter(today);
                final mark = future ? DayMark.nothingDue : markOf(day);
                final (
                  IconData? icon,
                  Color bg,
                  Color fg,
                  String word,
                ) = switch (mark) {
                  DayMark.taken => (
                    Icons.check_rounded,
                    context.brand.successContainer,
                    context.brand.success,
                    s.statusTaken,
                  ),
                  DayMark.missed => (
                    Icons.close_rounded,
                    scheme.errorContainer,
                    scheme.error,
                    s.statusMissed,
                  ),
                  DayMark.pending => (
                    Icons.circle,
                    scheme.tertiaryContainer,
                    scheme.tertiary,
                    s.statusNotYet,
                  ),
                  DayMark.nothingDue => (
                    null,
                    scheme.surfaceContainerHigh,
                    scheme.onSurfaceVariant,
                    '',
                  ),
                };
                return Semantics(
                  label: '${(hindi ? _hi : _en)[i]} $word',
                  excludeSemantics: true,
                  child: Column(
                    children: [
                      Text(
                        (hindi ? _hi : _en)[i],
                        style: theme.textTheme.labelMedium?.copyWith(
                          color: isToday ? scheme.primary : null,
                          fontWeight: isToday ? FontWeight.w800 : null,
                        ),
                      ),
                      const SizedBox(height: 6),
                      Container(
                        width: 42,
                        height: 42,
                        decoration: BoxDecoration(
                          color: bg,
                          shape: BoxShape.circle,
                          border: isToday
                              ? Border.all(color: scheme.primary, width: 2.5)
                              : null,
                        ),
                        child: icon == null
                            ? null
                            : Icon(
                                icon,
                                color: fg,
                                size: mark == DayMark.pending ? 12 : 24,
                              ),
                      ),
                    ],
                  ),
                );
              },
            ),
          ),
      ],
    );
  }
}

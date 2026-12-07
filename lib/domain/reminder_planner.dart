import '../core/l10n/app_strings.dart';
import '../core/plain_language.dart';
import 'dose_alarm.dart';
import 'dose_clock.dart';
import 'schedule_engine.dart';
import 'scheduled_medicine.dart';
import 'sig.dart';

/// One alarm to hand to the phone.
class PlannedReminder {
  const PlannedReminder({
    required this.id,
    required this.slot,
    required this.attempt,
    required this.at,
    required this.title,
    required this.body,
  });

  final int id;
  final DoseSlot slot;

  /// 0 at the time, 1 at +30, 2 at +60.
  final int attempt;
  bool get nudge => attempt > 0;
  final DateTime at;
  final String title;
  final String body;

  /// Which slot on which day: what the app opens for when the notification
  /// is tapped, or wakes the phone.
  String get payload => AlarmPayload(slot: slot, date: dayOf(at)).encode();
}

/// The caretaker's SMS for one slot, if it is still not fully taken by then.
class CaretakerAlert {
  const CaretakerAlert({
    required this.slot,
    required this.date,
    required this.at,
    required this.names,
  });

  final DoseSlot slot;

  /// Midnight of the slot's day.
  final DateTime date;
  final DateTime at;
  final List<String> names;

  /// Matches the dose log's key, so the phone can check it without the app.
  String get key => '${date.toIso8601String()}|${slot.name}';
}

/// Which alarms should exist right now. Pure, and plugin-free, so all of it is
/// tested on a laptop; only handing the result to the OS is platform code.
///
/// Three alarms per due slot — at the time, +30, +60 — then the caretaker is
/// told at +75 (ADR-37, revised). Never for SOS, a finished course, a stopped
/// medicine, or a slot fully taken.
abstract final class ReminderPlanner {
  /// Derived from the slot, never random, so a re-sync replaces an alarm
  /// instead of adding a second one.
  static int idFor(DoseSlot slot, int attempt) =>
      slot.index * DoseClock.alarms + attempt;

  static List<PlannedReminder> plan({
    required Iterable<ScheduledMedicine> medicines,
    required bool Function(DateTime date, DoseSlot slot) taken,
    required DateTime now,
    required AppStrings strings,
  }) {
    final out = <PlannedReminder>[];
    for (final slot in DoseSlot.values) {
      // The next occurrence of this slot that still needs a reminder: today's
      // if an alarm is still ahead and it is not taken, else tomorrow's.
      for (final day in [now, now.add(const Duration(days: 1))]) {
        final due = ScheduleEngine.dueOn(medicines, day)[slot];
        if (due == null || due.isEmpty) continue;
        if (taken(day, slot)) continue;
        final last = DoseClock.alarmAt(day, slot, DoseClock.alarms - 1);
        if (!last.isAfter(now)) continue; // this one is past; try tomorrow

        final names = due.map((m) => m.name).join(', ');
        final slotName = PlainLanguage.slot(slot, strings);
        for (var a = 0; a < DoseClock.alarms; a++) {
          final at = DoseClock.alarmAt(day, slot, a);
          if (!at.isAfter(now)) continue;
          out.add(
            PlannedReminder(
              id: idFor(slot, a),
              slot: slot,
              attempt: a,
              at: at,
              title: a == 0
                  ? '$slotName · ${strings.medicineSchedule}'
                  : '$slotName · ${strings.statusNotYet}',
              body: a == 0 ? names : '${strings.tickAsYouGo} $names',
            ),
          );
        }
        break;
      }
    }
    out.sort((a, b) => a.at.compareTo(b.at));
    return out;
  }

  /// One per slot that is due and not yet missed: today's if its +75 is still
  /// ahead, else tomorrow's.
  static List<CaretakerAlert> caretakerAlerts({
    required Iterable<ScheduledMedicine> medicines,
    required bool Function(DateTime date, DoseSlot slot) taken,
    required DateTime now,
  }) {
    final out = <CaretakerAlert>[];
    for (final slot in DoseSlot.values) {
      for (final day in [now, now.add(const Duration(days: 1))]) {
        final due = ScheduleEngine.dueOn(medicines, day)[slot];
        if (due == null || due.isEmpty || taken(day, slot)) continue;
        final at = DoseClock.missedAt(day, slot);
        if (!at.isAfter(now)) continue;
        out.add(
          CaretakerAlert(
            slot: slot,
            date: dayOf(day),
            at: at,
            names: [for (final m in due) m.name],
          ),
        );
        break;
      }
    }
    return out;
  }
}

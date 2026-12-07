import 'scheduled_medicine.dart';
import 'sig.dart';

/// Clock times behind the four slots. The patient picks them; they drive
/// reminders only, and the patient still sees सुबह / दोपहर / रात.
///
///     10:00 ──── 10:30 ──── 11:00 ──── 11:15 ─────▶
///     alarm 1    alarm 2    alarm 3    caretaker told
///                                      (by SMS, if anything is still not taken)
abstract final class DoseClock {
  static const defaults = {
    DoseSlot.morning: (10, 0),
    DoseSlot.afternoon: (13, 0),
    DoseSlot.evening: (19, 0),
    DoseSlot.night: (21, 0),
  };

  // ponytail: one global set at start-up from AppPrefs and on every change;
  // pass a clock object around if a second patient ever shares a phone.
  static Map<DoseSlot, (int, int)> times = Map.of(defaults);

  /// Between alarms.
  static const remindAgainAfter = Duration(minutes: 30);

  /// Three alarms: at the time, +30 and +60.
  static const alarms = 3;

  /// After the third alarm has had a quarter of an hour: the slot is missed
  /// and the caretaker is told.
  static const missedAfter = Duration(minutes: 75);

  static DateTime dueAt(DateTime date, DoseSlot slot) {
    final d = dayOf(date);
    final (h, m) = times[slot]!;
    return DateTime(d.year, d.month, d.day, h, m);
  }

  static DateTime alarmAt(DateTime date, DoseSlot slot, int attempt) =>
      dueAt(date, slot).add(remindAgainAfter * attempt);

  static DateTime missedAt(DateTime date, DoseSlot slot) =>
      dueAt(date, slot).add(missedAfter);

  /// "morning=10:00,afternoon=13:00,…" — how [AppPrefs] keeps them.
  static String encode(Map<DoseSlot, (int, int)> t) => [
    for (final e in t.entries)
      '${e.key.name}=${e.value.$1}:${e.value.$2.toString().padLeft(2, '0')}',
  ].join(',');

  static Map<DoseSlot, (int, int)> decode(String? s) {
    final out = Map.of(defaults);
    for (final part in (s ?? '').split(',')) {
      final m = RegExp(r'^(\w+)=(\d{1,2}):(\d{2})$').firstMatch(part);
      if (m == null) continue;
      final slot = DoseSlot.values.asNameMap()[m[1]];
      final h = int.parse(m[2]!), min = int.parse(m[3]!);
      if (slot != null && h < 24 && min < 60) out[slot] = (h, min);
    }
    return out;
  }
}

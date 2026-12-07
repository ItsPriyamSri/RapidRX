import '../../core/l10n/app_strings.dart';
import '../../core/storage/app_prefs.dart';
import '../../domain/reminder_planner.dart';
import '../../domain/scheduled_medicine.dart';
import '../../domain/sig.dart';
import '../../platform/caretaker_sms.dart';
import '../../platform/dose_reminders.dart';
import '../caregiver/plan_summary.dart';
import 'dose_log_store.dart';

/// Plan from the medicines and the log, then hand it all to the phone: the
/// patient's three alarms per slot and, with [prefs], the caretaker's SMS.
Future<ReminderStatus> syncReminders({
  required DoseReminders reminders,
  required Iterable<ScheduledMedicine> medicines,
  required DoseLogStore logs,
  required AppStrings strings,
  AppPrefs? prefs,
  DateTime? now,
}) async {
  final at = now ?? DateTime.now();
  bool taken(DateTime date, DoseSlot slot) => logs.isTaken(date, slot);
  if (prefs != null) {
    await CaretakerSms.schedule(
      ReminderPlanner.caretakerAlerts(
        medicines: medicines,
        taken: taken,
        now: at,
      ),
      phone: prefs.alertPhone,
      text: (a) =>
          '${PlanSummary.alert(name: prefs.name ?? '', slot: a.slot, taken: false, date: a.date, now: a.at, s: strings)}'
          ' ${a.names.join(', ')}',
    );
  }
  return reminders.sync(
    ReminderPlanner.plan(
      medicines: medicines,
      taken: taken,
      now: at,
      strings: strings,
    ),
  );
}

/// The words the schedule shows when reminders cannot run — or null.
String? reminderBanner(ReminderStatus status, AppStrings s) => switch (status) {
  ReminderStatus.ready => null,
  ReminderStatus.denied => s.remindersOff,
  ReminderStatus.unsupported => s.remindersUnavailable,
};

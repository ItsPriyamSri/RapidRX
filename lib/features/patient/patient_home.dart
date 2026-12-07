import 'package:material_3_expressive/material_3_expressive.dart';
import 'package:material_ui/material_ui.dart'
    hide CornerRounding, RoundedPolygon;

import '../../core/app_state.dart';
import '../../core/dev_flags.dart';
import '../../core/feedback/haptics.dart';
import '../../core/l10n/app_language.dart';
import '../../core/l10n/app_strings.dart';
import '../../core/l10n/l10n.dart';
import '../../core/l10n/strings_alarm.dart';
import '../../core/l10n/strings_caretaker.dart';
import '../../core/l10n/strings_flow.dart';
import '../../core/l10n/strings_home.dart';
import '../../core/plain_language.dart';
import '../../core/theme/app_theme.dart';
import '../../core/voice/voice_prompt.dart';
import '../../core/widgets/app_bar_actions.dart';
import '../../core/widgets/choice_group.dart';
import '../../core/widgets/pictograms.dart';
import '../../core/widgets/week_strip.dart';
import '../../domain/dose_alarm.dart';
import '../../domain/dose_clock.dart';
import '../../domain/schedule_engine.dart';
import '../../domain/scheduled_medicine.dart';
import '../../domain/sig.dart';
import '../../platform/dose_reminders.dart';
import '../caregiver/family.dart';
import '../doses/alarm_launcher.dart';
import '../doses/dose_log_store.dart';
import '../doses/reminder_sync.dart';
import '../doses/schedule_screen.dart';
import '../medicines/medicine_db_asset.dart';
import '../medicines/medicine_store.dart';
import '../pairing/patient_pairing.dart';
import '../pairing/patient_scan_screen.dart';
import '../sync/sync_queue.dart';
import '../visit/visit.dart';
import '../visit/visit_repository.dart';
import '../wizard/wizard_controller.dart';
import '../wizard/wizard_models.dart';
import '../wizard/wizard_screen.dart';
import 'prescriptions_screen.dart';

/// The patient's home (redesign v2): Today · Prescriptions · Family, with the
/// "+" menu going straight into a hub tile.
class PatientHome extends StatefulWidget {
  const PatientHome({
    super.key,
    required this.onRestart,
    this.demoTools = DevFlags.demoTools,
    this.clock = DateTime.now,
  });

  final VoidCallback onRestart;
  final bool demoTools;
  final DateTime Function() clock;

  @override
  State<PatientHome> createState() => _PatientHomeState();
}

class _PatientHomeState extends State<PatientHome> {
  int _tab = 0;

  /// Bumped after anything that may change the medicines or the log, so the
  /// tabs reload.
  int _generation = 0;

  void _reload() {
    if (mounted) setState(() => _generation++);
  }

  Future<void> _after(Future<void> Function() action) async {
    await action();
    _reload();
  }

  @override
  Widget build(BuildContext context) {
    final s = L10n.of(context);
    final body = switch (_tab) {
      0 => TodayView(
        key: ValueKey('today-$_generation'),
        clock: widget.clock,
        onSettings: () => _settings(context),
        onAdd: () => _after(() => openWizard(context)),
        onSchedule: () => _after(() => openSchedule(context)),
        onTake: (slot) => _takeNow(context, slot),
      ),
      1 => _PrescriptionsTab(key: ValueKey('rx-$_generation')),
      _ => _FamilyTab(onChanged: _reload),
    };

    return Scaffold(
      // The add menu sits in the body, not the FAB slot: a floating snackbar
      // stacks above a Scaffold FAB, and it should sit on the nav bar.
      body: Stack(
        children: [
          Positioned.fill(child: body),
          if (_tab == 0) Positioned(right: 16, bottom: 16, child: _addMenu(s)),
        ],
      ),
      bottomNavigationBar: M3ENavigationBar(
        selectedIndex: _tab,
        onDestinationSelected: (i) {
          Haptics.tap();
          setState(() {
            _tab = i;
            _generation++;
          });
        },
        destinations: [
          M3ENavigationBarDestination(
            icon: const Icon(Icons.today_outlined),
            selectedIcon: const Icon(Icons.today_rounded),
            label: s.navToday,
          ),
          M3ENavigationBarDestination(
            icon: const Icon(Icons.description_outlined),
            selectedIcon: const Icon(Icons.description_rounded),
            label: s.navPrescriptions,
          ),
          M3ENavigationBarDestination(
            icon: const Icon(Icons.family_restroom_outlined),
            selectedIcon: const Icon(Icons.family_restroom_rounded),
            label: s.navFamily,
          ),
        ],
      ),
    );
  }

  Widget _addMenu(AppStrings s) {
    M3EFabMenuItem item(IconData icon, String label, InputKind kind) =>
        M3EFabMenuItem(
          icon: Icon(icon),
          label: label,
          onPressed: () => _after(() => openWizard(context, start: kind)),
        );
    return M3EFabMenu(
      size: M3EFabSize.large,
      color: M3EFabColor.primaryFilled,
      items: [
        item(
          Icons.photo_camera_rounded,
          s.tilePrescription,
          InputKind.prescription,
        ),
        item(Icons.record_voice_over_rounded, s.tileDoctor, InputKind.doctor),
        item(Icons.receipt_long_rounded, s.tileBill, InputKind.bill),
        item(Icons.medication_rounded, s.tilePharmacist, InputKind.pharmacist),
      ],
    );
  }

  Future<void> _takeNow(BuildContext context, DoseSlot slot) async {
    final opened = await openDoseAlarm(
      Navigator.of(context),
      AlarmPayload(slot: slot, date: widget.clock()),
      state: AppScope.of(context),
      clock: widget.clock,
      onClosed: _reload,
    );
    if (!opened) _reload();
  }

  void _settings(BuildContext context) {
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      builder: (sheet) => _SettingsSheet(
        demoTools: widget.demoTools,
        onSchedule: () {
          Navigator.pop(sheet);
          _after(() => openSchedule(context));
        },
        onCaretaker: () {
          Navigator.pop(sheet);
          setState(() => _tab = 2);
        },
        onDemo: () {
          Navigator.pop(sheet);
          _showDemoSheet(context);
        },
        onRestart: () {
          Navigator.pop(sheet);
          widget.onRestart();
        },
      ),
    );
  }
}

// ── Today ────────────────────────────────────────────────────────────────

/// What matters now, first: the due dose, then today's slots, then the week.
class TodayView extends StatefulWidget {
  const TodayView({
    super.key,
    required this.onSettings,
    required this.onAdd,
    required this.onSchedule,
    required this.onTake,
    this.clock = DateTime.now,
  });

  final VoidCallback onSettings;
  final VoidCallback onAdd;
  final VoidCallback onSchedule;
  final void Function(DoseSlot) onTake;
  final DateTime Function() clock;

  @override
  State<TodayView> createState() => _TodayViewState();
}

class _TodayViewState extends State<TodayView> {
  late final Future<(List<ScheduledMedicine>, DoseLogStore)> _data = () async {
    final store = await MedicineStore.load();
    return (store.active(), await DoseLogStore.load());
  }();

  @override
  Widget build(BuildContext context) {
    return FutureBuilder(
      future: _data,
      builder: (context, snap) {
        final data = snap.data;
        if (data == null) return const SizedBox.expand();
        return _today(context, data.$1, data.$2);
      },
    );
  }

  Widget _today(
    BuildContext context,
    List<ScheduledMedicine> meds,
    DoseLogStore logs,
  ) {
    final s = L10n.of(context);
    final theme = Theme.of(context);
    final now = widget.clock();
    final today = ScheduleEngine.dueOn(meds, now).entries.toList();
    final sos = ScheduleEngine.whenNeeded(meds, now);
    DoseStatus st(DoseSlot slot) => logs.statusOf(now, now, slot);
    MapEntry<DoseSlot, List<ScheduledMedicine>>? first(DoseStatus want) {
      for (final e in today) {
        if (st(e.key) == want) return e;
      }
      return null;
    }

    final due = first(DoseStatus.dueNow);
    final next = first(DoseStatus.notYet);
    final missed = first(DoseStatus.missed);
    final name = AppScope.maybeOf(context)?.prefs.name ?? '';

    final Widget hero;
    final String spoken;
    if (meds.isEmpty) {
      hero = _HeroCard.empty(onAdd: widget.onAdd);
      spoken = '${s.emptyTitle}. ${s.emptyWhy}';
    } else if (due != null) {
      hero = _HeroCard.dose(
        kind: _HeroKind.due,
        slot: due.key,
        medicines: due.value,
        onTake: () => widget.onTake(due.key),
      );
      spoken =
          '${s.dueNow}. ${PlainLanguage.slot(due.key, s)}. '
          '${due.value.map((m) => m.name).join(', ')}.';
    } else if (missed != null && next == null) {
      hero = _HeroCard.dose(
        kind: _HeroKind.missed,
        slot: missed.key,
        medicines: missed.value,
        onTake: () => widget.onTake(missed.key),
      );
      spoken = '${s.statusMissed}. ${PlainLanguage.slot(missed.key, s)}.';
    } else if (next != null) {
      hero = _HeroCard.dose(
        kind: _HeroKind.next,
        slot: next.key,
        medicines: next.value,
      );
      spoken =
          '${s.upNext}. ${PlainLanguage.slot(next.key, s)}, '
          '${_time(next.key)}.';
    } else {
      hero = const _HeroCard.done();
      spoken = s.allDoneToday;
    }

    return VoicePrompt(
      text: '${s.greeting(now.hour, name)}. $spoken',
      child: SafeArea(
        bottom: false,
        child: ListView(
          padding: const EdgeInsets.fromLTRB(20, 8, 20, 140),
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(
                    s.greeting(now.hour, name),
                    style: theme.textTheme.headlineMedium,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
                IconButton.filledTonal(
                  tooltip: s.settings,
                  iconSize: 28,
                  constraints: const BoxConstraints.tightFor(
                    width: AppTheme.tapTarget,
                    height: AppTheme.tapTarget,
                  ),
                  icon: const Icon(Icons.settings_outlined),
                  onPressed: widget.onSettings,
                ),
              ],
            ),
            const SizedBox(height: 16),
            hero,
            if (meds.isNotEmpty) ...[
              const SizedBox(height: 24),
              Text(s.thisWeek, style: theme.textTheme.titleLarge),
              const SizedBox(height: 12),
              WeekStrip(now: now, markOf: (d) => logs.markFor(now, d, meds)),
            ],
            if (today.isNotEmpty) ...[
              const SizedBox(height: 28),
              Row(
                children: [
                  Expanded(
                    child: Text(
                      s.todayTitle,
                      style: theme.textTheme.titleLarge,
                    ),
                  ),
                  TextButton.icon(
                    icon: const Icon(Icons.calendar_month_rounded),
                    label: Text(s.schedule),
                    onPressed: widget.onSchedule,
                  ),
                ],
              ),
              const SizedBox(height: 4),
              for (var i = 0; i < today.length; i++)
                _SlotRow(
                  slot: today[i].key,
                  medicines: today[i].value,
                  status: st(today[i].key),
                  last: i == today.length - 1,
                  onTap: switch (st(today[i].key)) {
                    DoseStatus.dueNow ||
                    DoseStatus.missed => () => widget.onTake(today[i].key),
                    _ => null,
                  },
                ),
            ],
            if (sos.isNotEmpty) ...[
              const SizedBox(height: 12),
              Text(
                s.takeOnlyWhenNeeded(sos.map((m) => m.name).join(', ')),
                style: theme.textTheme.bodySmall,
              ),
            ],
          ],
        ),
      ),
    );
  }
}

String _time(DoseSlot slot) {
  final (h, m) = DoseClock.times[slot]!;
  return '${h.toString().padLeft(2, '0')}:${m.toString().padLeft(2, '0')}';
}

enum _HeroKind { due, missed, next }

/// The one big card at the top of Today. Expressive shape (sunny badge) only
/// here, so it reads as the thing to do now.
class _HeroCard extends StatelessWidget {
  const _HeroCard.dose({
    required _HeroKind this.kind,
    required DoseSlot this.slot,
    required this.medicines,
    this.onTake,
  }) : onAdd = null;

  const _HeroCard.empty({required VoidCallback this.onAdd})
    : kind = null,
      slot = null,
      medicines = const [],
      onTake = null;

  const _HeroCard.done()
    : kind = null,
      slot = null,
      medicines = const [],
      onTake = null,
      onAdd = null;

  final _HeroKind? kind;
  final DoseSlot? slot;
  final List<ScheduledMedicine> medicines;
  final VoidCallback? onTake;
  final VoidCallback? onAdd;

  @override
  Widget build(BuildContext context) {
    final s = L10n.of(context);
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;

    final (Color bg, Color fg) = switch (kind) {
      _HeroKind.due => (scheme.tertiaryContainer, scheme.onTertiaryContainer),
      _HeroKind.missed => (scheme.errorContainer, scheme.onErrorContainer),
      _HeroKind.next => (scheme.primaryContainer, scheme.onPrimaryContainer),
      null when onAdd != null => (
        scheme.primaryContainer,
        scheme.onPrimaryContainer,
      ),
      null => (scheme.secondaryContainer, scheme.onSecondaryContainer),
    };
    final badgeColor = switch (kind) {
      _HeroKind.due => scheme.tertiary,
      _HeroKind.missed => scheme.error,
      _ => scheme.primary,
    };
    final IconData badgeIcon = switch (kind) {
      null when onAdd != null => Icons.add_a_photo_rounded,
      null => Icons.check_rounded,
      _ => slotIcon(slot!),
    };

    final String eyebrow;
    final String title;
    final String? detail;
    switch (kind) {
      case null when onAdd != null:
        eyebrow = s.navToday;
        title = s.emptyTitle;
        detail = s.emptyWhy;
      case null:
        eyebrow = s.navToday;
        title = s.allDoneToday;
        detail = s.allDoneWhy;
      case final _HeroKind k:
        eyebrow = switch (k) {
          _HeroKind.due => s.dueNow,
          _HeroKind.missed => s.statusMissed,
          _HeroKind.next => s.upNext,
        };
        title = '${PlainLanguage.slot(slot!, s)} · ${_time(slot!)}';
        detail =
            '${s.medicineCount(medicines.length)}: '
            '${medicines.map((m) => m.name).join(', ')}';
    }

    return Semantics(
      container: true,
      child: Container(
        padding: const EdgeInsets.fromLTRB(22, 22, 22, 22),
        decoration: BoxDecoration(
          color: bg,
          borderRadius: BorderRadius.circular(AppTheme.cardRadius + 4),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                M3EShapeContainer(
                  kind: kind == _HeroKind.due
                      ? M3EShapeKind.sunny
                      : M3EShapeKind.cookie9Sided,
                  width: 72,
                  height: 72,
                  color: badgeColor,
                  child: Icon(badgeIcon, size: 36, color: scheme.surface),
                ),
                const SizedBox(width: 16),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        eyebrow.toUpperCase(),
                        style: theme.textTheme.labelMedium?.copyWith(
                          color: fg,
                          letterSpacing: 1.2,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        title,
                        style: theme.textTheme.headlineSmall?.copyWith(
                          color: fg,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 14),
            Text(
              detail,
              style: theme.textTheme.bodyMedium?.copyWith(color: fg),
            ),
            if (onTake != null || onAdd != null) ...[
              const SizedBox(height: 18),
              FilledButton.icon(
                style: kind == _HeroKind.missed
                    ? FilledButton.styleFrom(backgroundColor: scheme.error)
                    : null,
                icon: Icon(
                  onAdd != null
                      ? Icons.add_rounded
                      : Icons.medication_liquid_rounded,
                ),
                label: Text(
                  onAdd != null ? s.addPrescription : s.takeMedicines,
                ),
                onPressed: () {
                  Haptics.tap();
                  (onTake ?? onAdd)!();
                },
              ),
            ],
          ],
        ),
      ),
    );
  }
}

/// One slot on the Today timeline: a dot and connector, then the slot, then
/// its status as an icon and a word (never colour alone).
class _SlotRow extends StatelessWidget {
  const _SlotRow({
    required this.slot,
    required this.medicines,
    required this.status,
    required this.last,
    this.onTap,
  });

  final DoseSlot slot;
  final List<ScheduledMedicine> medicines;
  final DoseStatus status;
  final bool last;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final s = L10n.of(context);
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final (IconData icon, Color color, String word) = switch (status) {
      DoseStatus.taken => (
        Icons.check_circle_rounded,
        context.brand.success,
        s.statusTaken,
      ),
      DoseStatus.missed => (Icons.error_rounded, scheme.error, s.statusMissed),
      DoseStatus.dueNow => (
        Icons.notifications_active_rounded,
        scheme.tertiary,
        s.statusDueNow,
      ),
      DoseStatus.notYet => (
        Icons.schedule_rounded,
        scheme.onSurfaceVariant,
        s.statusNotYet,
      ),
    };

    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(AppTheme.radius),
      child: IntrinsicHeight(
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            SizedBox(
              width: 36,
              child: Column(
                children: [
                  const SizedBox(height: 18),
                  Icon(icon, color: color, size: 30),
                  if (!last)
                    Expanded(
                      child: Container(
                        width: 3,
                        margin: const EdgeInsets.symmetric(vertical: 4),
                        decoration: BoxDecoration(
                          color: scheme.outlineVariant,
                          borderRadius: BorderRadius.circular(2),
                        ),
                      ),
                    ),
                ],
              ),
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Padding(
                padding: const EdgeInsets.symmetric(vertical: 14),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      '${PlainLanguage.slot(slot, s)} · ${_time(slot)}',
                      style: theme.textTheme.titleMedium,
                    ),
                    Text(
                      medicines.map((m) => m.name).join(', '),
                      style: theme.textTheme.bodySmall,
                    ),
                    const SizedBox(height: 2),
                    Text(
                      word,
                      style: theme.textTheme.labelLarge?.copyWith(
                        color: color,
                        fontSize: 18,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// ── Prescriptions and Family tabs ────────────────────────────────────────

class _PrescriptionsTab extends StatelessWidget {
  const _PrescriptionsTab({super.key});

  static Future<(List<PrescriptionRecord>, Set<String>)> _load() async {
    final store = await MedicineStore.load();
    final queue = await SyncQueue.load();
    final records = store.records();
    return (
      records,
      {
        for (final r in records)
          if (queue.waitingFor(r.id)) r.id,
      },
    );
  }

  @override
  Widget build(BuildContext context) => FutureBuilder(
    future: _load(),
    builder: (context, snap) {
      final data = snap.data;
      if (data == null) return const SizedBox.expand();
      return PrescriptionsScreen(records: data.$1, waiting: data.$2);
    },
  );
}

class _FamilyTab extends StatelessWidget {
  const _FamilyTab({required this.onChanged});

  final VoidCallback onChanged;

  @override
  Widget build(BuildContext context) {
    final s = L10n.of(context);
    final state = AppScope.of(context);
    final theme = Theme.of(context);
    final linked = LinkedCaretaker.of(state.prefs);
    return Scaffold(
      appBar: AppBar(title: Text(s.navFamily)),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(20, 8, 20, 32),
        children: [
          Card(
            child: Padding(
              padding: const EdgeInsets.all(20),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Row(
                    children: [
                      M3EShapeContainer(
                        kind: M3EShapeKind.cookie9Sided,
                        width: 56,
                        height: 56,
                        color: theme.colorScheme.secondaryContainer,
                        child: Icon(
                          Icons.family_restroom_rounded,
                          color: theme.colorScheme.onSecondaryContainer,
                        ),
                      ),
                      const SizedBox(width: 14),
                      Expanded(
                        child: Text(
                          s.yourCaretaker,
                          style: theme.textTheme.titleLarge,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 14),
                  caretakerLine(context, state, s, onUnlinked: onChanged),
                ],
              ),
            ),
          ),
          const SizedBox(height: 20),
          if (linked == null) ...[
            Text(s.scanCaretakerQrWhy, style: theme.textTheme.bodyMedium),
            const SizedBox(height: 16),
            FilledButton.icon(
              icon: const Icon(Icons.qr_code_scanner_rounded),
              label: Text(s.scanCaretakerQr),
              onPressed: () async {
                await openScanCaretaker(context);
                onChanged();
              },
            ),
          ],
        ],
      ),
    );
  }
}

// ── Settings ─────────────────────────────────────────────────────────────

class _SettingsSheet extends StatelessWidget {
  const _SettingsSheet({
    required this.demoTools,
    required this.onSchedule,
    required this.onCaretaker,
    required this.onDemo,
    required this.onRestart,
  });

  final bool demoTools;
  final VoidCallback onSchedule;
  final VoidCallback onCaretaker;
  final VoidCallback onDemo;
  final VoidCallback onRestart;

  @override
  Widget build(BuildContext context) {
    final s = L10n.of(context);
    final state = AppScope.of(context);
    final theme = Theme.of(context);
    Widget row(IconData icon, String label, VoidCallback onTap) => ListTile(
      minTileHeight: AppTheme.tapTarget,
      leading: Icon(icon, color: theme.colorScheme.primary, size: 28),
      title: Text(label, style: theme.textTheme.titleMedium),
      trailing: const Icon(Icons.chevron_right_rounded),
      onTap: onTap,
    );
    return SafeArea(
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(20, 0, 20, 20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(s.settings, style: theme.textTheme.headlineSmall),
            const SizedBox(height: 16),
            Text(s.languageLabel, style: theme.textTheme.titleMedium),
            const SizedBox(height: 8),
            ChoiceGroup<AppLanguage>(
              options: AppLanguage.values,
              label: (l) => l == AppLanguage.en ? 'English' : 'हिंदी',
              selected: state.language,
              onChanged: state.setLanguage,
            ),
            const SizedBox(height: 8),
            SwitchListTile(
              contentPadding: EdgeInsets.zero,
              value: state.voiceHelp,
              onChanged: state.setVoiceHelp,
              title: Text(s.readAloud, style: theme.textTheme.titleMedium),
            ),
            row(Icons.alarm_rounded, s.slotTimesSetting, onSchedule),
            row(Icons.family_restroom_rounded, s.caretakerSetting, onCaretaker),
            if (demoTools) row(Icons.science_outlined, s.demoTools, onDemo),
            const SizedBox(height: 16),
            OutlinedButton.icon(
              icon: const Icon(Icons.restart_alt_rounded),
              label: Text(s.startAgain),
              onPressed: onRestart,
            ),
            const SizedBox(height: 6),
            Text(
              s.startAgainWhy,
              textAlign: TextAlign.center,
              style: theme.textTheme.bodySmall,
            ),
          ],
        ),
      ),
    );
  }
}

// ── Navigation helpers ───────────────────────────────────────────────────

Future<void> openPrescriptions(BuildContext context) async {
  final navigator = Navigator.of(context);
  final (records, waiting) = await _PrescriptionsTab._load();
  await navigator.push(
    MaterialPageRoute<void>(
      builder: (_) => PrescriptionsScreen(records: records, waiting: waiting),
    ),
  );
}

/// The month, slot times and strip photos: one tap down from Today.
Future<void> openSchedule(BuildContext context) async {
  final navigator = Navigator.of(context);
  final state = AppScope.of(context);
  final store = await MedicineStore.load();
  final logs = await DoseLogStore.load();
  final family = familyNotifier(state);
  final strings = AppStrings(state.language);
  final reminders = DoseReminders();
  // Every open is a full re-sync, and the banner shows what really happened.
  final status = await syncReminders(
    reminders: reminders,
    medicines: store.active(),
    logs: logs,
    strings: strings,
    prefs: state.prefs,
  );
  await navigator.push(
    MaterialPageRoute<void>(
      builder: (routeContext) => ScheduleScreen(
        store: store,
        logs: logs,
        reminderBanner: reminderBanner(status, strings),
        // Nothing runs in the background, so opening the schedule is when
        // missed doses are found and queued alerts get another go.
        onOpened: (meds, now) async {
          await family.drainOutbox(now: now);
          await family.checkMissed(meds, logs, now: now);
        },
        onConfirmed: (slot, date) async {
          // The nudge must never fire for a dose already taken.
          await reminders.cancelSlot(slot);
          await family.doseTaken(slot, date, now: DateTime.now());
          await syncReminders(
            reminders: reminders,
            medicines: store.active(),
            logs: logs,
            strings: strings,
            prefs: state.prefs,
          );
        },
        onShare: () => sharePlan(routeContext, store.active()),
      ),
    ),
  );
}

Future<void> openScanCaretaker(BuildContext context) {
  final prefs = AppScope.of(context).prefs;
  return Navigator.of(context).push(
    MaterialPageRoute<void>(
      builder: (_) => PatientScanScreen(pairing: PatientPairing(prefs: prefs)),
    ),
  );
}

/// Start (or resume) a new prescription, optionally straight into one hub
/// tile. A visit left half-way is picked up where it was.
Future<void> openWizard(BuildContext context, {InputKind? start}) async {
  final navigator = Navigator.of(context);
  final state = AppScope.of(context);
  final strings = AppStrings(state.language);
  final sync = AppScope.maybeOf(context)?.sync;
  final repository = await VisitRepository.load();
  final store = await MedicineStore.load();
  final controller = VisitWizardController(
    visit: repository.loadDraft() ?? Visit.start(),
    repository: repository,
    store: store,
    sync: sync,
    db: await loadMedicineDb(),
  );
  await navigator.push(
    MaterialPageRoute<void>(
      builder: (_) => WizardScreen(controller: controller, start: start),
    ),
  );
  controller.dispose();
  // New medicines mean new alarms.
  await syncReminders(
    reminders: DoseReminders(),
    medicines: store.active(),
    logs: await DoseLogStore.load(),
    strings: strings,
    prefs: state.prefs,
  );
}

void _showDemoSheet(BuildContext context) {
  final s = L10n.of(context);
  showModalBottomSheet<void>(
    context: context,
    builder: (sheet) => SafeArea(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(20, 0, 20, 20),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(s.doseDemo, style: Theme.of(sheet).textTheme.titleLarge),
            const SizedBox(height: 16),
            FilledButton.icon(
              icon: const Icon(Icons.alarm_on_rounded),
              label: Text(s.doseDemoNow),
              onPressed: () {
                Navigator.pop(sheet);
                openDoseDemo(context);
              },
            ),
            const SizedBox(height: 12),
            OutlinedButton.icon(
              icon: const Icon(Icons.lock_clock_outlined),
              label: Text(s.doseDemoRing),
              onPressed: () {
                Navigator.pop(sheet);
                openDoseDemo(context, ring: true);
              },
            ),
            const SizedBox(height: 8),
            Text(
              s.doseDemoRingWhy,
              textAlign: TextAlign.center,
              style: Theme.of(sheet).textTheme.bodySmall,
            ),
          ],
        ),
      ),
    ),
  );
}

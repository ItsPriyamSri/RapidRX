import 'package:flutter/services.dart';
import 'package:material_3_expressive/material_3_expressive.dart';
import 'package:material_ui/material_ui.dart'
    hide CornerRounding, RoundedPolygon;

import '../../core/l10n/strings_flow.dart';
import '../../domain/dose_clock.dart';

import '../../core/l10n/app_strings.dart';
import '../../core/l10n/l10n.dart';
import '../../core/l10n/strings_alarm.dart';
import '../../core/plain_language.dart';
import '../../core/theme/app_theme.dart';
import '../../core/widgets/step_progress.dart';
import '../../core/voice/voice_prompt.dart';
import '../../core/widgets/pictograms.dart';
import '../../domain/medicine_form.dart';
import '../../domain/scheduled_medicine.dart';
import '../../domain/sig.dart';
import '../../platform/dose_reminders.dart';
import '../../platform/photo_thumb.dart';
import 'dose_log_store.dart';

/// A strip photo by its stored path. Injectable so a test can supply one;
/// null falls back to the form pictogram.
typedef MedicinePhoto = Widget? Function(String path);

Widget? storedPhoto(String path) => photoThumb(path, size: 160);

/// What wakes the phone when a dose is due: one medicine at a time.
///
/// Each page shows the strip as it looks in the patient's hand (front and
/// back photos, or the form pictogram), the name in English letters and the
/// dose as pictures. **Yes, taken** logs that medicine and moves on; on the
/// last one it reads **Taken all**, and only then are the slot's remaining
/// alarms cancelled. **Not now** asks first, then closes the app: what was
/// answered stays taken, the rest stays due, and the next alarm (or opening
/// the app) starts again from the first medicine not taken. A demo writes
/// nothing.
class AlarmScreen extends StatefulWidget {
  const AlarmScreen({
    super.key,
    required this.slot,
    required this.date,
    required this.medicines,
    required this.logs,
    this.reminders,
    this.clock = DateTime.now,
    this.demo = false,
    this.photoOf = storedPhoto,
    this.onTaken,
    this.onLater,
    this.quit = SystemNavigator.pop,
  });

  final DoseSlot slot;
  final DateTime date;

  /// Everything due in the slot; ones already answered Yes are skipped.
  final List<ScheduledMedicine> medicines;
  final DoseLogStore logs;

  /// Where the slot's alarms are cancelled once it is complete. Null in a
  /// golden.
  final DoseReminders? reminders;
  final DateTime Function() clock;
  final bool demo;
  final MedicinePhoto photoOf;

  /// After the screen has closed with the slot complete: the caregiver
  /// alert and the re-sync. A slow network must never hold the alarm open.
  final void Function(DoseSlot slot, DateTime date)? onTaken;

  /// After "Not now": re-sync, so the next alarm is what the plan says.
  final void Function(DoseSlot slot, DateTime date)? onLater;

  /// Closes the app after "Not now". Injected by tests.
  final Future<void> Function() quit;

  @override
  State<AlarmScreen> createState() => _AlarmScreenState();
}

class _AlarmScreenState extends State<AlarmScreen> {
  late final List<ScheduledMedicine> _walk = () {
    if (widget.demo) return widget.medicines;
    final taken = widget.logs.takenIds(widget.date, widget.slot);
    final left = [
      for (final m in widget.medicines)
        if (!taken.contains(m.id)) m,
    ];
    return left.isEmpty ? widget.medicines : left;
  }();
  int _i = 0;
  bool _busy = false;

  ScheduledMedicine get _current => _walk[_i];
  bool get _last => _i == _walk.length - 1;

  /// After the third alarm the caretaker is told next, so the dialog says so.
  bool get _lastAlarm => !widget.clock().isBefore(
    DoseClock.alarmAt(widget.date, widget.slot, DoseClock.alarms - 1),
  );

  Future<void> _yes() async {
    setState(() => _busy = true);
    var complete = _last;
    if (!widget.demo) {
      final log = await widget.logs.logOne(
        date: widget.date,
        slot: widget.slot,
        medicineId: _current.id,
        dueIds: [for (final m in widget.medicines) m.id],
        at: widget.clock(),
      );
      complete = log.complete;
      // Before anything else: no alarm may ring for a slot fully taken.
      if (complete) await widget.reminders?.cancelSlot(widget.slot);
    }
    if (!mounted) return;
    if (!_last) {
      setState(() {
        _i++;
        _busy = false;
      });
      return;
    }
    final s = L10n.of(context);
    _close(true, widget.demo ? s.alarmDemoDone : s.doseSaved);
    if (!widget.demo && complete) {
      widget.onTaken?.call(widget.slot, widget.date);
    }
  }

  Future<void> _notNow() async {
    final s = L10n.of(context);
    final close = await showDialog<bool>(
      context: context,
      builder: (dialog) => AlertDialog(
        title: Text(s.notNowTitle),
        content: Text(_lastAlarm ? s.notNowLastBody : s.notNowBody),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialog, false),
            child: Text(s.goBack),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(dialog, true),
            child: Text(s.closeApp),
          ),
        ],
      ),
    );
    if (close != true || !mounted) return;
    if (widget.demo) {
      _close(false, s.alarmDemoDone);
      return;
    }
    widget.onLater?.call(widget.slot, widget.date);
    Navigator.of(context).pop(false);
    await widget.quit();
  }

  void _close(bool taken, String message) {
    final messenger = ScaffoldMessenger.of(context);
    Navigator.of(context).pop(taken);
    messenger.showSnackBar(SnackBar(content: Text(message)));
  }

  @override
  Widget build(BuildContext context) {
    final s = L10n.of(context);
    final text = Theme.of(context).textTheme;
    final still = MediaQuery.of(context).disableAnimations;

    return VoicePrompt(
      key: ValueKey(_i),
      text: spokenAlarm(s, widget.slot, _current, first: _i == 0),
      child: Scaffold(
        backgroundColor: context.colors.surface,
        body: SafeArea(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              if (widget.demo) _DemoBanner(text: s.alarmDemoBanner),
              Padding(
                padding: const EdgeInsets.fromLTRB(20, 20, 20, 8),
                child: Row(
                  children: [
                    M3EShapeContainer(
                      kind: M3EShapeKind.sunny,
                      width: 80,
                      height: 80,
                      color: context.colors.tertiaryContainer,
                      child: Icon(
                        slotIcon(widget.slot),
                        size: 40,
                        color: context.colors.onTertiaryContainer,
                      ),
                    ),
                    const SizedBox(width: 16),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            PlainLanguage.slot(widget.slot, s),
                            style: text.headlineMedium?.copyWith(
                              fontSize: 34,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                          Text(
                            _walk.length > 1
                                ? s.medicineOf(_i + 1, _walk.length)
                                : s.takeMedicine,
                            style: text.bodyMedium?.copyWith(
                              fontSize: 22,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
              if (_walk.length > 1)
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 20),
                  child: StepProgress(value: (_i + 1) / _walk.length),
                ),
              Expanded(
                child: AnimatedSwitcher(
                  duration: still
                      ? Duration.zero
                      : const Duration(milliseconds: 350),
                  switchInCurve: Curves.easeOutBack,
                  transitionBuilder: (child, a) => SlideTransition(
                    position: Tween(
                      begin: const Offset(.25, 0),
                      end: Offset.zero,
                    ).animate(a),
                    child: FadeTransition(opacity: a, child: child),
                  ),
                  child: ListView(
                    key: ValueKey(_current.id),
                    padding: const EdgeInsets.fromLTRB(20, 16, 20, 8),
                    children: [
                      _AlarmMedicine(
                        medicine: _current,
                        front: _photo(_current.stripFront),
                        back: _photo(_current.stripBack),
                        strings: s,
                      ),
                    ],
                  ),
                ),
              ),
              _Answers(
                question: s.alarmQuestion,
                yes: _last ? s.takenAll : s.yesTaken,
                no: s.notNow,
                onYes: _busy ? null : _yes,
                onNo: _busy ? null : _notNow,
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget? _photo(String? path) => path == null ? null : widget.photoOf(path);
}

/// One page, read aloud: the slot on the first page, then the medicine with
/// its dose, then the question.
String spokenAlarm(
  AppStrings s,
  DoseSlot slot,
  ScheduledMedicine medicine, {
  bool first = true,
}) => [
  if (first) '${PlainLanguage.slot(slot, s)}. ${s.alarmTitle}.',
  '${medicine.name}, ${_doseWords(medicine.sig, s)}.',
  s.alarmQuestion,
  s.alarmPressYesOrNo,
].join(' ');

String _doseWords(Sig sig, AppStrings s) {
  final units = sig.unitsPerDose;
  return [
    if (units == 1)
      s.alarmOneTablet
    else if (units == .5)
      s.halfTablet
    else
      s.tablets(units == units.roundToDouble() ? units.round() : units),
    if (sig.food == FoodTiming.before) s.beforeFood,
    if (sig.food == FoodTiming.after) s.afterFood,
  ].join(', ');
}

class _AlarmMedicine extends StatelessWidget {
  const _AlarmMedicine({
    required this.medicine,
    required this.front,
    required this.back,
    required this.strings,
  });

  final ScheduledMedicine medicine;
  final Widget? front;
  final Widget? back;
  final AppStrings strings;

  @override
  Widget build(BuildContext context) {
    final strips = [
      if (front != null) (front!, strings.stripFront),
      if (back != null) (back!, strings.stripBack),
    ];
    return Semantics(
      label: '${medicine.name}. ${_doseWords(medicine.sig, strings)}',
      child: Container(
        padding: const EdgeInsets.all(18),
        decoration: BoxDecoration(
          color: context.colors.surfaceContainerLowest,
          borderRadius: BorderRadius.circular(AppTheme.cardRadius + 4),
          boxShadow: const [
            BoxShadow(
              color: Color(0x14000000),
              blurRadius: 12,
              offset: Offset(0, 4),
            ),
          ],
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // The strip as it looks in the hand; the pictogram without one.
            if (strips.isEmpty)
              Center(
                child: SizedBox(
                  width: 140,
                  height: 140,
                  child: FormPictogram(
                    form: formOf(medicine.name),
                    strings: strings,
                  ),
                ),
              )
            else
              Row(
                children: [
                  for (final (i, (photo, label)) in strips.indexed) ...[
                    if (i > 0) const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        children: [
                          AspectRatio(
                            aspectRatio: 1,
                            child: ClipRRect(
                              borderRadius: BorderRadius.circular(20),
                              child: FittedBox(
                                fit: BoxFit.cover,
                                clipBehavior: Clip.hardEdge,
                                child: photo,
                              ),
                            ),
                          ),
                          const SizedBox(height: 6),
                          Text(
                            label,
                            style: TextStyle(
                              fontSize: 18,
                              fontWeight: FontWeight.w600,
                              color: context.colors.onSurfaceVariant,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ],
              ),
            const SizedBox(height: 18),
            // English letters, as on the strip in their hand.
            Text(
              medicine.name,
              textAlign: TextAlign.center,
              style: const TextStyle(
                fontFamily: AppTheme.displayFamily,
                fontFamilyFallback: AppTheme.fontFamilyFallback,
                fontSize: 34,
                fontWeight: FontWeight.w700,
                height: 1.15,
              ),
            ),
            if (medicine.strength != null &&
                !medicine.name.contains(medicine.strength!))
              Text(
                medicine.strength!,
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontSize: 22,
                  fontWeight: FontWeight.w600,
                  color: context.colors.onSurfaceVariant,
                ),
              ),
            const SizedBox(height: 14),
            Wrap(
              alignment: WrapAlignment.center,
              spacing: 10,
              runSpacing: 10,
              children: [
                DoseDots(units: medicine.sig.unitsPerDose, strings: strings),
                FoodPictogram(food: medicine.sig.food, strings: strings),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _Answers extends StatelessWidget {
  const _Answers({
    required this.question,
    required this.yes,
    required this.no,
    required this.onYes,
    required this.onNo,
  });

  final String question;
  final String yes;
  final String no;
  final VoidCallback? onYes;
  final VoidCallback? onNo;

  static const _label = TextStyle(
    fontFamily: AppTheme.displayFamily,
    fontFamilyFallback: AppTheme.fontFamilyFallback,
    fontSize: 30,
    fontWeight: FontWeight.w800,
  );

  @override
  Widget build(BuildContext context) => Container(
    decoration: BoxDecoration(
      color: context.colors.surfaceContainer,
      borderRadius: BorderRadius.vertical(
        top: Radius.circular(AppTheme.cardRadius),
      ),
    ),
    padding: const EdgeInsets.fromLTRB(20, 14, 20, 18),
    child: Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(
          question,
          textAlign: TextAlign.center,
          style: const TextStyle(fontSize: 24, fontWeight: FontWeight.w700),
        ),
        const SizedBox(height: 12),
        // The tick and cross are icons, not "✓" / "✗" in the label: the
        // bundled fonts have no such glyphs, and offline there is no
        // fallback to fetch.
        FilledButton.icon(
          style: FilledButton.styleFrom(
            minimumSize: const Size.fromHeight(96),
            textStyle: _label,
            iconSize: 40,
          ),
          icon: const Icon(Icons.check_rounded),
          onPressed: onYes,
          label: Text(yes),
        ),
        const SizedBox(height: 12),
        FilledButton.tonalIcon(
          style: FilledButton.styleFrom(
            minimumSize: const Size.fromHeight(80),
            backgroundColor: context.brand.soft,
            foregroundColor: context.colors.onSurface,
            textStyle: _label.copyWith(fontSize: 26),
            iconSize: 34,
          ),
          icon: const Icon(Icons.schedule_rounded),
          onPressed: onNo,
          label: Text(no),
        ),
      ],
    ),
  );
}

class _DemoBanner extends StatelessWidget {
  const _DemoBanner({required this.text});

  final String text;

  @override
  Widget build(BuildContext context) => Container(
    color: context.colors.tertiaryContainer,
    padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 10),
    child: Row(
      children: [
        Icon(
          Icons.science_outlined,
          color: context.colors.onTertiaryContainer,
          size: 24,
        ),
        const SizedBox(width: 10),
        Expanded(
          child: Text(
            text,
            style: TextStyle(
              color: context.colors.onTertiaryContainer,
              fontSize: 17,
              fontWeight: FontWeight.w700,
            ),
          ),
        ),
      ],
    ),
  );
}

import 'dart:async';
import 'dart:convert';

import 'package:material_3_expressive/material_3_expressive.dart';
import 'package:material_ui/material_ui.dart'
    hide CornerRounding, RoundedPolygon;

import 'core/app_state.dart';
import 'core/dev_flags.dart';
import 'core/l10n/app_strings.dart';
import 'core/l10n/l10n.dart';
import 'core/storage/app_prefs.dart';
import 'core/theme/app_theme.dart';
import 'core/voice/voice_guide.dart';
import 'core/widgets/phone_shell.dart';
import 'features/doses/alarm_launcher.dart';
import 'features/caregiver/caregiver_home.dart';
import 'features/health/pmjay_client.dart';
import 'features/medicines/medicine_store.dart';
import 'features/sync/sync_queue.dart';
import 'features/sync/sync_service.dart';
import 'platform/network_status.dart';
import 'platform/notices.dart';
import 'features/onboarding/splash_screen.dart';
import 'features/onboarding/welcome_screen.dart';
import 'features/pairing/caretaker_confirm_screen.dart';
import 'features/pairing/caretaker_pairing.dart';
import 'features/pairing/caretaker_qr_screen.dart';
import 'features/patient/patient_home.dart';
import 'platform/dose_reminders.dart';

enum _Stage { splash, welcome, caretakerQr, caretakerConfirm, ready }

class RapidRxApp extends StatefulWidget {
  const RapidRxApp({
    super.key,
    required this.prefs,
    this.stageDelay = const Duration(seconds: 3),
    this.showSplash = true,
    this.voice,
    this.pmjay,
    this.reminders,
    this.enableSync = true,
  });

  final AppPrefs prefs;

  /// How long the splash and "saving" screens stay up. Injectable, because a
  /// real three-second `Future.delayed` under fake test time hangs forever.
  final Duration stageDelay;

  final bool showSplash;

  /// Injected by tests; the app builds its own.
  final VoiceGuide? voice;

  /// Injected by tests; the app uses the demo lookup.
  final PmjayClient? pmjay;

  /// Injected by tests; the app uses the phone's alarm service.
  final DoseReminders? reminders;

  /// Off in tests that do not exercise syncing.
  final bool enableSync;

  @override
  State<RapidRxApp> createState() => _RapidRxAppState();
}

class _RapidRxAppState extends State<RapidRxApp> {
  late final AppState _state = AppState(widget.prefs)..addListener(_syncVoice);
  late final VoiceGuide _voice = widget.voice ?? VoiceGuide();
  final _navigator = GlobalKey<NavigatorState>();
  late final DoseAlarmRouter _alarms = DoseAlarmRouter(
    navigatorKey: _navigator,
    state: _state,
    reminders: widget.reminders,
  );
  late final CaretakerPairing _pairing = CaretakerPairing(prefs: _prefs);

  @override
  void initState() {
    super.initState();
    _syncVoice();
    // After the first frame, so there is a navigator to open the alarm on —
    // including the alarm that started the app from cold.
    WidgetsBinding.instance.addPostFrameCallback((_) => _alarms.start());
    _startSync();
  }

  /// Offline save and sync for the whole app: drains the queue whenever the
  /// connection comes back.
  Future<void> _startSync() async {
    if (!widget.enableSync) return;
    final queue = await SyncQueue.load();
    final store = await MedicineStore.load();
    if (!mounted) return;
    _state.sync = SyncService(
      queue: queue,
      network: NetworkStatus(),
      notices: Notices(),
      strings: AppStrings(_state.language),
      store: store,
      pmjay: widget.pmjay,
      onPmjayCard: (card) =>
          _prefs.setFoundAyushmanCard(jsonEncode(card.toJson())),
    )..start();
    unawaited(_state.sync!.drainNow());
  }

  /// Voice speaks only when the build allows it and the user asked for it.
  void _syncVoice() {
    final on = DevFlags.voiceEnabled && _state.voiceHelp;
    if (_voice.enabled && !on) _voice.stopAll();
    _voice.enabled = on;
  }

  late _Stage _stage = widget.showSplash ? _Stage.splash : _resume();

  AppPrefs get _prefs => widget.prefs;

  /// Where to pick up on launch: the welcome page until it has a name and a
  /// role, then home (a caretaker sees their QR first, until linked or "later").
  _Stage _resume() {
    if (_prefs.name == null || _prefs.role == null) return _Stage.welcome;
    if (_prefs.role == AppRole.caregiver) {
      if (_prefs.caretakerType == null) return _Stage.welcome;
      return _caretakerNext();
    }
    return _Stage.ready;
  }

  _Stage _caretakerNext() =>
      _prefs.linkedPatientJson == null && !_prefs.caretakerPairLater
      ? _Stage.caretakerQr
      : _Stage.ready;

  void _go(_Stage stage) => setState(() => _stage = stage);

  @override
  void dispose() {
    _alarms.dispose();
    _state.sync?.dispose();
    _voice.stopAll();
    _state.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AppScope(
      state: _state,
      child: ListenableBuilder(
        listenable: _state,
        builder: (context, _) => MaterialApp(
          title: 'RapidRX',
          navigatorKey: _navigator,
          debugShowCheckedModeBanner: false,
          theme: AppTheme.light(),
          // Scopes live in the builder, not around `home`, so pushed routes
          // can find them too.
          builder: (context, child) => M3ETheme(
            data: AppTheme.expressive(),
            child: L10n(
              language: _state.language,
              child: VoiceScope(
                guide: _voice,
                child: PhoneShell(child: child!),
              ),
            ),
          ),
          home: KeyedSubtree(key: ValueKey(_stage), child: _screen()),
        ),
      ),
    );
  }

  Widget _screen() {
    switch (_stage) {
      case _Stage.splash:
        return SplashScreen(
          duration: widget.stageDelay,
          onDone: () => _go(_resume()),
        );

      case _Stage.welcome:
        return WelcomeScreen(onDone: _welcomed);

      case _Stage.caretakerQr:
        return CaretakerQrScreen(
          pairing: _pairing,
          onEnterCode: () => _go(_Stage.caretakerConfirm),
          onLater: () async {
            await _pairing.later();
            _go(_Stage.ready);
          },
        );

      case _Stage.caretakerConfirm:
        return CaretakerConfirmScreen(
          pairing: _pairing,
          onBack: () => _go(_Stage.caretakerQr),
          onLinked: () => _go(_Stage.ready),
        );

      case _Stage.ready:
        return switch (_state.role) {
          null => WelcomeScreen(onDone: _welcomed),
          AppRole.patient => PatientHome(onRestart: _restart),
          AppRole.caregiver => CaregiverHome(onRestart: _restart),
        };
    }
  }

  Future<void> _welcomed(WelcomeAnswers a) async {
    await _prefs.setName(a.name);
    await _state.setLanguage(_state.language);
    await _state.setVoiceHelp(a.readAloud);
    if (a.age != null) await _prefs.setHealth(age: a.age!);
    if (a.phone != null) await _prefs.setPhoneNumber(a.phone!);
    if (a.caretakerType case final type?) await _prefs.setCaretakerType(type);
    await _state.setRole(a.role);
    _go(a.role == AppRole.caregiver ? _caretakerNext() : _Stage.ready);
  }

  Future<void> _restart() async {
    await _prefs.clearIdentity();
    await _state.setRole(null);
    _go(_Stage.welcome);
  }
}

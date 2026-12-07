import 'package:material_ui/material_ui.dart';

import '../../core/feedback/haptics.dart';
import '../../core/feedback/pressable.dart';
import '../../core/l10n/app_strings.dart';
import '../../core/l10n/l10n.dart';
import '../../core/l10n/strings_flow.dart';
import '../../core/theme/app_theme.dart';
import '../../core/widgets/step_progress.dart';
import '../../core/voice/voice_prompt.dart';
import '../../domain/mention.dart';
import '../../domain/scheduled_medicine.dart';
import '../../platform/dictation.dart';
import '../doses/strip_photos_screen.dart';
import '../recording/clip_player.dart';
import '../visit/capture_tools.dart';
import '../visit/consent_sheet.dart';
import '../visit/visit.dart';
import 'input_pages.dart';
import 'steps/hub_step.dart';
import 'steps/placement_step.dart';
import 'steps/verify_step.dart';
import 'wizard_controller.dart';
import 'wizard_models.dart';

/// Adding a prescription: the hub (any two of four inputs), verify, then the
/// patient's times and approve. After approval, strip photos are offered.
class WizardScreen extends StatefulWidget {
  const WizardScreen({
    super.key,
    required this.controller,
    this.dictation,
    this.audio,
    this.player,
    this.photos,
    this.consent = askConsent,
    this.onApproved,
    this.offerStrips = offerStripPhotos,
    this.start,
  });

  /// Open this hub tile straight away (the Home "+" menu).
  final InputKind? start;

  final VisitWizardController controller;
  final Dictation? dictation;
  final AudioCapture? audio;

  /// Plays a kept recording back.
  final ClipPlayer? player;
  final PhotoCapture? photos;
  final Future<bool> Function(BuildContext) consent;

  /// Called after approval, with what went onto the schedule.
  final void Function(List<ScheduledMedicine>)? onApproved;

  /// Asked after approval: add strip photos now?
  final Future<bool> Function(BuildContext) offerStrips;

  @override
  State<WizardScreen> createState() => _WizardScreenState();
}

class _WizardScreenState extends State<WizardScreen> {
  late final Dictation _dictation = widget.dictation ?? Dictation();
  late final AudioCapture _audio = widget.audio ?? AudioCapture();
  late final ClipPlayer _player = widget.player ?? ClipPlayer();
  late final PhotoCapture _photos = widget.photos ?? PhotoCapture();
  bool _busy = false;
  bool _asked = false;

  VisitWizardController get c => widget.controller;

  @override
  void initState() {
    super.initState();
    c.addListener(_changed);
    // Consent is a gate: asked once, before anything is captured.
    WidgetsBinding.instance.addPostFrameCallback((_) async {
      await _askConsent();
      final start = widget.start;
      if (start != null && c.visit.consent && mounted) await _open(start);
    });
  }

  Future<void> _askConsent() async {
    if (c.visit.consent || _asked || !mounted) return;
    _asked = true;
    final ok = await widget.consent(context);
    if (!mounted) return;
    if (!ok) {
      Navigator.of(context).maybePop();
      return;
    }
    c.visit.consent = true;
    await c.repository.save(c.visit);
  }

  void _changed() => setState(() {});

  @override
  void dispose() {
    c.removeListener(_changed);
    _audio.dispose();
    if (widget.player == null) _player.dispose();
    super.dispose();
  }

  Future<void> _open(InputKind k) async {
    final navigator = Navigator.of(context);
    Future<void> push(Widget page) =>
        navigator.push(MaterialPageRoute<bool>(builder: (_) => page));
    switch (k) {
      case InputKind.prescription:
        if (await askPrinted(context, c)) {
          await push(
            PhotoInputPage(
              controller: c,
              label: PhotoLabel.prescription,
              photos: _photos,
            ),
          );
        }
      case InputKind.bill:
        await push(
          PhotoInputPage(
            controller: c,
            label: PhotoLabel.bill,
            photos: _photos,
          ),
        );
      case InputKind.doctor || InputKind.pharmacist:
        await push(
          VoiceInputPage(
            controller: c,
            who: k == InputKind.doctor ? SourceKind.doctor : SourceKind.chemist,
            dictation: _dictation,
            audio: _audio,
            player: _player,
          ),
        );
    }
  }

  Future<void> _next() async {
    setState(() => _busy = true);
    await c.next();
    if (mounted) setState(() => _busy = false);
  }

  Future<void> _approve() async {
    setState(() => _busy = true);
    final approved = await c.approve();
    if (!mounted) return;
    widget.onApproved?.call(approved);
    final s = L10n.of(context);
    final navigator = Navigator.of(context);
    final messenger = ScaffoldMessenger.of(context);
    // Two notices, because they are two different facts: the prescription is
    // kept, and the daily schedule changed.
    messenger
      ..showSnackBar(SnackBar(content: Text(s.prescriptionSaved)))
      ..showSnackBar(SnackBar(content: Text(s.scheduleUpdated)));
    if (approved.isNotEmpty && await widget.offerStrips(context)) {
      await navigator.push(
        MaterialPageRoute<bool>(
          builder: (_) =>
              StripPhotosScreen(medicines: approved, store: c.store),
        ),
      );
    }
    navigator.pop(approved);
  }

  /// "4 of 5 checked", above Next on the verify step.
  (int, int) _decided() => (
    c.rows.where((r) {
      final d = c.decisionOf(r);
      return d.confirmed || d.leftOut;
    }).length,
    c.rows.length,
  );

  String _title(AppStrings s) => switch (c.step) {
    WizardStep.hub => s.hubTitle,
    WizardStep.verify => s.verifyTitle,
    WizardStep.placement => s.placementTitle,
  };

  Widget _body() => switch (c.step) {
    WizardStep.hub => HubStep(controller: c, onOpen: _open),
    WizardStep.verify => VerifyStep(controller: c, dictation: _dictation),
    WizardStep.placement => PlacementStep(controller: c),
  };

  @override
  Widget build(BuildContext context) {
    final s = L10n.of(context);
    final text = Theme.of(context).textTheme;
    final last = c.step == WizardStep.placement;
    final ready = c.canGoNext && !_busy;

    return PopScope(
      canPop: !c.canGoBack,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) c.back();
      },
      child: VoicePrompt(
        key: ValueKey(c.step),
        text: _title(s),
        child: Scaffold(
          appBar: AppBar(
            title: Text(_title(s)),
            bottom: PreferredSize(
              preferredSize: const Size.fromHeight(34),
              child: Padding(
                padding: const EdgeInsets.fromLTRB(20, 0, 20, 8),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    StepProgress(
                      value: c.stepNumber / VisitWizardController.stepCount,
                    ),
                    const SizedBox(height: 6),
                    Text(
                      s.stepOf(c.stepNumber, VisitWizardController.stepCount),
                      style: text.labelMedium?.copyWith(fontSize: 15),
                    ),
                  ],
                ),
              ),
            ),
          ),
          body: Column(
            children: [
              // Nothing is blocked: the session is saved, and syncs later.
              if (c.offline) _OfflineBanner(text: s.offlineSaved),
              Expanded(
                child: AnimatedSwitcher(
                  duration: MediaQuery.disableAnimationsOf(context)
                      ? Duration.zero
                      : const Duration(milliseconds: 280),
                  switchInCurve: Curves.easeOutBack,
                  child: KeyedSubtree(key: ValueKey(c.step), child: _body()),
                ),
              ),
            ],
          ),
          bottomNavigationBar: _BottomBar(
            wide: last,
            status: c.step == WizardStep.verify && c.rows.isNotEmpty
                ? _decided()
                : null,
            left: c.canGoBack
                ? TextButton(onPressed: c.back, child: Text(s.back))
                : null,
            right: Pressable(
              enabled: ready,
              child: FilledButton(
                onPressed: !ready
                    ? null
                    : last
                    ? Haptics.on(_approve, HapticKind.confirm)
                    : Haptics.on(_next),
                child: _busy
                    ? const SizedBox.square(
                        dimension: 26,
                        child: CircularProgressIndicator(strokeWidth: 3),
                      )
                    : Text(last ? s.approve : s.next),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _BottomBar extends StatelessWidget {
  const _BottomBar({
    required this.right,
    this.left,
    this.wide = false,
    this.status,
  });

  final Widget? left;

  /// Done and total, shown as a bar and a line above the buttons.
  final (int, int)? status;
  final Widget right;

  /// Give the main button more room — "Approve and add" is three words.
  final bool wide;

  @override
  Widget build(BuildContext context) => Container(
    color: Theme.of(context).colorScheme.surfaceContainer,
    padding: const EdgeInsets.fromLTRB(12, 12, 20, 12),
    child: SafeArea(
      top: false,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (status case (final done, final total)) ...[
            Padding(
              padding: const EdgeInsets.fromLTRB(8, 0, 0, 6),
              child: Text(
                L10n.of(context).checkedOf(done, total),
                style: Theme.of(context).textTheme.labelMedium,
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(8, 0, 0, 10),
              child: StepProgress(value: done / total),
            ),
          ],
          Row(
            children: [
              Expanded(
                flex: wide ? 2 : 1,
                // heightFactor 1: a bottom bar gets the whole screen's height as a
                // loose limit, and a plain Align would take all of it.
                child: Align(
                  alignment: Alignment.centerLeft,
                  heightFactor: 1,
                  child: left,
                ),
              ),
              Expanded(flex: wide ? 3 : 1, child: right),
            ],
          ),
        ],
      ),
    ),
  );
}

class _OfflineBanner extends StatelessWidget {
  const _OfflineBanner({required this.text});

  final String text;

  @override
  Widget build(BuildContext context) => Container(
    width: double.infinity,
    padding: const EdgeInsets.fromLTRB(20, 10, 20, 10),
    color: context.brand.soft,
    child: Row(
      children: [
        Icon(Icons.cloud_off_rounded, color: context.colors.primary),
        const SizedBox(width: 10),
        Expanded(
          child: Text(
            text,
            style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w600),
          ),
        ),
      ],
    ),
  );
}

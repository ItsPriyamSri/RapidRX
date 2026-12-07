import 'package:cross_file/cross_file.dart';
import 'package:material_3_expressive/material_3_expressive.dart';
import 'package:material_ui/material_ui.dart'
    hide CornerRounding, RoundedPolygon;

import '../../core/feedback/haptics.dart';
import '../../core/l10n/app_strings.dart';
import '../../core/l10n/l10n.dart';
import '../../core/l10n/strings_flow.dart';
import '../../core/theme/app_theme.dart';
import '../../core/voice/voice_prompt.dart';
import '../../domain/mention.dart';
import '../../platform/dictation.dart';
import '../../platform/photo_thumb.dart';
import '../recording/clip_player.dart';
import '../visit/capture_tools.dart';
import '../visit/visit.dart';
import 'steps/takeaways_step.dart';
import 'steps/words_step.dart';
import 'wizard_controller.dart';
import 'wizard_models.dart';

/// "Is it printed?" first: handwriting is never read (it would clash with
/// the other inputs later). True when the person should go on to the photo.
Future<bool> askPrinted(BuildContext context, VisitWizardController c) async {
  final s = L10n.of(context);
  final printed = await showModalBottomSheet<bool>(
    context: context,
    showDragHandle: true,
    builder: (sheet) => SafeArea(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(24, 0, 24, 24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              s.printedQuestion,
              style: Theme.of(sheet).textTheme.headlineMedium,
            ),
            const SizedBox(height: 20),
            FilledButton.icon(
              icon: const Icon(Icons.print_outlined),
              label: Text(s.printedYes),
              onPressed: () => Navigator.pop(sheet, true),
            ),
            const SizedBox(height: 12),
            OutlinedButton.icon(
              icon: const Icon(Icons.draw_outlined),
              label: Text(s.printedNo),
              onPressed: () => Navigator.pop(sheet, false),
            ),
          ],
        ),
      ),
    ),
  );
  if (printed != false || !context.mounted) return printed ?? false;
  // Honest about why, then skip it.
  final skip = await showModalBottomSheet<bool>(
    context: context,
    showDragHandle: true,
    builder: (sheet) => SafeArea(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(24, 0, 24, 24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Icon(Icons.draw_outlined, size: 40, color: sheet.brand.warning),
            const SizedBox(height: 12),
            Text(s.handwrittenWhy, style: Theme.of(sheet).textTheme.bodyLarge),
            const SizedBox(height: 20),
            FilledButton(
              onPressed: () => Navigator.pop(sheet, true),
              child: Text(s.okSkipIt),
            ),
          ],
        ),
      ),
    ),
  );
  if (skip == true) await c.markHandwritten();
  return false;
}

/// One photo for the prescription or the bill tile: read on the phone, kept
/// only if medicines can be read on it, otherwise turned away with the reason.
class PhotoInputPage extends StatefulWidget {
  const PhotoInputPage({
    super.key,
    required this.controller,
    required this.label,
    required this.photos,
  });

  final VisitWizardController controller;
  final PhotoLabel label;
  final PhotoCapture photos;

  @override
  State<PhotoInputPage> createState() => _PhotoInputPageState();
}

class _PhotoInputPageState extends State<PhotoInputPage> {
  bool _reading = false;
  PhotoRejection? _rejected;

  VisitWizardController get c => widget.controller;

  Future<void> _take(Future<XFile?> Function() pick) async {
    final file = await pick();
    if (file == null || !mounted) return;
    setState(() {
      _reading = true;
      _rejected = null;
    });
    final why = await c.addInputPhoto(file, widget.label);
    if (!mounted) return;
    setState(() {
      _reading = false;
      _rejected = why;
    });
    if (why == null) {
      Haptics.confirm();
      Navigator.of(context).pop(true);
    } else {
      Haptics.error();
    }
  }

  static String reason(PhotoRejection r, AppStrings s) => switch (r) {
    PhotoRejection.handwritten => s.rejectHandwritten,
    PhotoRejection.notMedical => s.rejectNotMedical,
    PhotoRejection.wrongKind => s.rejectWrongKind,
    PhotoRejection.noMedicines => s.rejectNoMedicines,
    PhotoRejection.cannotRead => s.rejectCannotRead,
  };

  @override
  Widget build(BuildContext context) {
    final s = L10n.of(context);
    final title = widget.label == PhotoLabel.bill
        ? s.photoOfBill
        : s.photoOfPrescription;
    final kept = c.visit.photosOf(widget.label).firstOrNull;
    return VoicePrompt(
      text: '$title. ${s.photoHow}',
      child: Scaffold(
        appBar: AppBar(title: Text(title)),
        body: ListView(
          padding: const EdgeInsets.fromLTRB(20, 8, 20, 24),
          children: [
            _PhotoFrame(
              reading: _reading,
              hint: s.photoHow,
              readingLabel: s.readingPhoto,
              kept: kept != null && !_reading && _rejected == null
                  ? photoThumb(kept.path, size: 320)
                  : null,
              onTap: _reading ? null : () => _take(widget.photos.camera),
            ),
            if (_rejected != null) ...[
              const SizedBox(height: 16),
              Container(
                padding: const EdgeInsets.all(18),
                decoration: BoxDecoration(
                  color: Theme.of(context).colorScheme.errorContainer,
                  borderRadius: BorderRadius.circular(AppTheme.cardRadius),
                ),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Icon(
                      Icons.block_rounded,
                      color: Theme.of(context).colorScheme.error,
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Text(
                        reason(_rejected!, s),
                        style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                          color: Theme.of(context).colorScheme.onErrorContainer,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ],
            const SizedBox(height: 24),
            FilledButton.icon(
              style: FilledButton.styleFrom(
                minimumSize: const Size.fromHeight(80),
              ),
              icon: const Icon(Icons.photo_camera_rounded, size: 30),
              label: Text(s.camera),
              onPressed: _reading ? null : () => _take(widget.photos.camera),
            ),
            const SizedBox(height: 12),
            FilledButton.tonalIcon(
              icon: const Icon(Icons.photo_library_outlined),
              label: Text(s.gallery),
              onPressed: _reading ? null : () => _take(widget.photos.gallery),
            ),
          ],
        ),
      ),
    );
  }
}

/// Where the photo goes: an empty frame with the how-to until one is kept,
/// the morphing loader while it is read, then the photo itself.
class _PhotoFrame extends StatelessWidget {
  const _PhotoFrame({
    required this.reading,
    required this.hint,
    required this.readingLabel,
    this.kept,
    this.onTap,
  });

  final bool reading;
  final String hint;
  final String readingLabel;
  final Widget? kept;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final Widget inside;
    if (reading) {
      inside = Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          const M3ELoadingIndicator(
            variant: M3ELoadingIndicatorVariant.contained,
            size: 88,
          ),
          const SizedBox(height: 16),
          Text(readingLabel, style: theme.textTheme.bodyMedium),
        ],
      );
    } else if (kept != null) {
      inside = SizedBox.expand(
        child: FittedBox(fit: BoxFit.cover, child: kept),
      );
    } else {
      inside = Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              Icons.document_scanner_outlined,
              size: 56,
              color: scheme.primary,
            ),
            const SizedBox(height: 14),
            Text(
              hint,
              textAlign: TextAlign.center,
              style: theme.textTheme.bodyMedium?.copyWith(
                color: scheme.onSurfaceVariant,
              ),
            ),
          ],
        ),
      );
    }
    return AspectRatio(
      aspectRatio: 4 / 3,
      child: Material(
        color: scheme.surfaceContainerLow,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppTheme.cardRadius),
          side: BorderSide(color: scheme.outlineVariant, width: 2),
        ),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onTap,
          child: Center(child: inside),
        ),
      ),
    );
  }
}

/// The doctor's or the pharmacist's explanation: record, then check what the
/// phone understood. Two pages, then back to the hub.
class VoiceInputPage extends StatefulWidget {
  const VoiceInputPage({
    super.key,
    required this.controller,
    required this.who,
    required this.dictation,
    required this.audio,
    this.player,
  });

  final VisitWizardController controller;
  final SourceKind who;
  final Dictation dictation;
  final AudioCapture audio;
  final ClipPlayer? player;

  @override
  State<VoiceInputPage> createState() => _VoiceInputPageState();
}

class _VoiceInputPageState extends State<VoiceInputPage> {
  bool _checking = false;

  VisitWizardController get c => widget.controller;

  @override
  void initState() {
    super.initState();
    c.addListener(_changed);
  }

  void _changed() => setState(() {});

  @override
  void dispose() {
    c.removeListener(_changed);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final s = L10n.of(context);
    final doctor = widget.who == SourceKind.doctor;
    final title = _checking
        ? (doctor ? s.takeawaysTitle : s.chemistTakeawaysTitle)
        : (doctor ? s.tileDoctor : s.tilePharmacist);
    final heard = c.wordsOf(widget.who).trim().isNotEmpty;
    return PopScope(
      canPop: !_checking,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) setState(() => _checking = false);
      },
      child: VoicePrompt(
        key: ValueKey(_checking),
        text: title,
        child: Scaffold(
          appBar: AppBar(title: Text(title)),
          body: _checking
              ? TakeawaysStep(controller: c, who: widget.who)
              : WordsStep(
                  controller: c,
                  who: widget.who,
                  dictation: widget.dictation,
                  audio: widget.audio,
                  player: widget.player,
                ),
          bottomNavigationBar: SafeArea(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(20, 8, 20, 12),
              child: FilledButton(
                onPressed: !heard
                    ? null
                    : Haptics.on(() {
                        if (_checking) {
                          Navigator.of(context).pop(true);
                        } else {
                          c.refreshTakeaways(widget.who);
                          setState(() => _checking = true);
                        }
                      }),
                child: Text(_checking ? s.done : s.next),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

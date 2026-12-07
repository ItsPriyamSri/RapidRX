import 'package:cross_file/cross_file.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/feedback/haptics.dart';
import '../../core/l10n/l10n.dart';
import '../../core/l10n/strings_flow.dart';
import '../../core/plain_language.dart';
import '../../core/theme/app_theme.dart';
import '../../core/voice/voice_prompt.dart';
import '../../domain/scheduled_medicine.dart';
import '../../platform/photo_thumb.dart';
import '../medicines/medicine_store.dart';
import '../visit/capture_tools.dart';
import '../visit/media_store.dart';

/// Offered once the schedule is made: photos of each strip, front and back,
/// so the reminder shows exactly what to pick up. Optional, and skippable per
/// medicine. True if the person chose to add them.
Future<bool> offerStripPhotos(BuildContext context) async {
  final s = L10n.of(context);
  final yes = await showModalBottomSheet<bool>(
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
              s.stripsTitle,
              style: Theme.of(sheet).textTheme.headlineMedium,
            ),
            const SizedBox(height: 8),
            Text(s.stripsOffer, style: Theme.of(sheet).textTheme.bodyMedium),
            const SizedBox(height: 20),
            FilledButton.icon(
              icon: const Icon(Icons.photo_camera_outlined),
              label: Text(s.stripsAdd),
              onPressed: () => Navigator.pop(sheet, true),
            ),
            const SizedBox(height: 8),
            TextButton(
              onPressed: () => Navigator.pop(sheet, false),
              child: Text(s.notNow),
            ),
          ],
        ),
      ),
    ),
  );
  return yes ?? false;
}

/// One medicine at a time: its name on top, Front and Back, then Next.
class StripPhotosScreen extends StatefulWidget {
  const StripPhotosScreen({
    super.key,
    required this.medicines,
    required this.store,
    this.photos,
    this.media,
  });

  final List<ScheduledMedicine> medicines;
  final MedicineStore store;
  final PhotoCapture? photos;
  final MediaStore? media;

  @override
  State<StripPhotosScreen> createState() => _StripPhotosScreenState();
}

class _StripPhotosScreenState extends State<StripPhotosScreen> {
  late final PhotoCapture _photos = widget.photos ?? PhotoCapture();
  late final MediaStore _media = widget.media ?? MediaStore();
  int _i = 0;
  String? _front, _back;

  ScheduledMedicine get _m => widget.medicines[_i];
  bool get _last => _i == widget.medicines.length - 1;

  @override
  void initState() {
    super.initState();
    _load();
  }

  void _load() {
    _front = _m.stripFront;
    _back = _m.stripBack;
  }

  Future<void> _take({required bool front}) async {
    final file = await _photos.camera();
    if (file == null || !mounted) return;
    final kept = await _media.keep(
      'strips',
      XFile(file.path),
      name: '${_m.id}_${front ? 'front' : 'back'}',
    );
    if (!mounted) return;
    setState(() => front ? _front = kept : _back = kept);
  }

  Future<void> _next({bool save = true}) async {
    if (save && (_front != _m.stripFront || _back != _m.stripBack)) {
      await widget.store.setStrips(_m.id, front: _front, back: _back);
    }
    if (!mounted) return;
    if (_last) {
      Haptics.confirm();
      Navigator.of(context).pop(true);
      return;
    }
    setState(() {
      _i++;
      _load();
    });
  }

  @override
  Widget build(BuildContext context) {
    final s = L10n.of(context);
    final text = Theme.of(context).textTheme;
    final n = widget.medicines.length;
    return VoicePrompt(
      key: ValueKey(_i),
      text:
          '${PlainLanguage.titleCase(_m.name)}. ${s.stripFront}, ${s.stripBack}.',
      child: Scaffold(
        appBar: AppBar(title: Text(s.stripsTitle)),
        body: ListView(
          padding: const EdgeInsets.fromLTRB(20, 8, 20, 24),
          children: [
            Text(s.medicineOf(_i + 1, n), style: text.labelMedium),
            const SizedBox(height: 4),
            Text([_m.name, ?_m.strength].join(' '), style: text.displayMedium),
            const SizedBox(height: 24),
            Row(
              children: [
                Expanded(
                  child: _Side(
                    label: s.stripFront,
                    path: _front,
                    onTap: () => _take(front: true),
                  ),
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: _Side(
                    label: s.stripBack,
                    path: _back,
                    onTap: () => _take(front: false),
                  ),
                ),
              ],
            ),
          ],
        ),
        bottomNavigationBar: SafeArea(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(12, 8, 20, 12),
            child: Row(
              children: [
                TextButton(
                  onPressed: () => _next(save: false),
                  child: Text(s.skipThisOne),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: FilledButton(
                    onPressed: Haptics.on(_next),
                    child: Text(_last ? s.finish : s.next),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _Side extends StatelessWidget {
  const _Side({required this.label, required this.path, required this.onTap});

  final String label;
  final String? path;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => Semantics(
    button: true,
    label: label,
    child: Material(
      color: path == null
          ? context.colors.surfaceContainer
          : context.colors.surfaceContainerLowest,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(AppTheme.cardRadius),
        side: BorderSide(
          color: path == null
              ? context.colors.outlineVariant
              : context.brand.success,
          width: 2,
        ),
      ),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: AspectRatio(
          aspectRatio: .8,
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              if (path != null)
                Expanded(child: photoThumb(path!, size: 160))
              else
                Icon(
                  Icons.add_a_photo_outlined,
                  size: 44,
                  color: context.colors.onSurfaceVariant,
                ),
              Padding(
                padding: const EdgeInsets.all(10),
                child: Text(
                  label,
                  style: Theme.of(context).textTheme.titleMedium,
                ),
              ),
            ],
          ),
        ),
      ),
    ),
  );
}

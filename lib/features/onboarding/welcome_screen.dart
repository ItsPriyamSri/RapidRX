import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/app_state.dart';
import '../../core/feedback/haptics.dart';
import '../../core/l10n/app_language.dart';
import '../../core/l10n/l10n.dart';
import '../../core/l10n/strings_home.dart';
import '../../core/storage/app_prefs.dart';
import '../../core/theme/app_theme.dart';
import '../../core/widgets/choice_group.dart';
import '../../core/widgets/rx_logo.dart';

/// What the welcome page collected.
class WelcomeAnswers {
  const WelcomeAnswers({
    required this.role,
    required this.name,
    required this.readAloud,
    this.age,
    this.phone,
    this.caretakerType,
  });

  final AppRole role;
  final String name;
  final bool readAloud;

  /// Patients only.
  final int? age;

  /// Caretakers only: missed-dose SMS goes here.
  final String? phone;
  final CaretakerType? caretakerType;
}

/// The whole first run on one page (redesign v2): language toggle, who the
/// phone is for, name, age or phone, read-aloud, Start.
class WelcomeScreen extends StatefulWidget {
  const WelcomeScreen({super.key, required this.onDone});

  final ValueChanged<WelcomeAnswers> onDone;

  @override
  State<WelcomeScreen> createState() => _WelcomeScreenState();
}

class _WelcomeScreenState extends State<WelcomeScreen> {
  AppRole _role = AppRole.patient;
  CaretakerType _type = CaretakerType.family;
  final _name = TextEditingController();
  final _age = TextEditingController();
  final _phone = TextEditingController();
  bool? _readAloud;
  bool _tried = false;

  @override
  void dispose() {
    _name.dispose();
    _age.dispose();
    _phone.dispose();
    super.dispose();
  }

  String? _nameError() =>
      _name.text.trim().isEmpty ? L10n.of(context).nameMissing : null;

  String? _ageError() {
    if (_role != AppRole.patient) return null;
    final s = L10n.of(context);
    final age = int.tryParse(_age.text.trim());
    if (age == null) return s.ageMissing;
    if (age < 1 || age > 120) return s.ageOutOfRange;
    return null;
  }

  String? _phoneError() =>
      _role == AppRole.caregiver && _phone.text.trim().length != 10
      ? L10n.of(context).phoneInvalid
      : null;

  void _start() {
    setState(() => _tried = true);
    if (_nameError() != null || _ageError() != null || _phoneError() != null) {
      Haptics.error();
      return;
    }
    Haptics.tap();
    final caretaker = _role == AppRole.caregiver;
    widget.onDone(
      WelcomeAnswers(
        role: _role,
        name: _name.text.trim(),
        readAloud: _readAloud ?? AppScope.of(context).voiceHelp,
        age: caretaker ? null : int.parse(_age.text.trim()),
        phone: caretaker ? _phone.text.trim() : null,
        caretakerType: caretaker ? _type : null,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final s = L10n.of(context);
    final state = AppScope.of(context);
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final caretaker = _role == AppRole.caregiver;

    return Scaffold(
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(20, 12, 20, 32),
          children: [
            Row(
              children: [
                const RxLogo(size: 52),
                const Spacer(),
                SizedBox(
                  width: 148,
                  child: ChoiceGroup<AppLanguage>(
                    height: 48,
                    options: AppLanguage.values,
                    label: (l) => l == AppLanguage.en ? 'EN' : 'हिं',
                    selected: state.language,
                    onChanged: state.setLanguage,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 28),
            Text(s.welcomeTitle, style: theme.textTheme.displayMedium),
            const SizedBox(height: 6),
            Text(
              s.welcomeLine,
              style: theme.textTheme.titleMedium?.copyWith(
                color: scheme.onSurfaceVariant,
                fontWeight: FontWeight.w400,
              ),
            ),
            const SizedBox(height: 32),
            _Label(s.whoFor),
            ChoiceGroup<AppRole>(
              options: AppRole.values,
              label: (r) => r == AppRole.patient ? s.forMe : s.forSomeone,
              selected: _role,
              onChanged: (r) => setState(() => _role = r),
            ),
            if (caretaker) ...[
              const SizedBox(height: 20),
              _Label(s.youAreTheir),
              ChoiceGroup<CaretakerType>(
                options: CaretakerType.values,
                label: (t) =>
                    t == CaretakerType.family ? s.family : s.paidCaretaker,
                selected: _type,
                onChanged: (t) => setState(() => _type = t),
              ),
            ],
            const SizedBox(height: 28),
            TextField(
              key: const ValueKey('welcome-name'),
              controller: _name,
              textCapitalization: TextCapitalization.words,
              textInputAction: TextInputAction.next,
              style: theme.textTheme.bodyLarge,
              onChanged: (_) => _tried ? setState(() {}) : null,
              decoration: InputDecoration(
                labelText: s.yourName,
                errorText: _tried ? _nameError() : null,
              ),
            ),
            const SizedBox(height: 16),
            if (!caretaker)
              TextField(
                key: const ValueKey('welcome-age'),
                controller: _age,
                keyboardType: TextInputType.number,
                inputFormatters: [
                  FilteringTextInputFormatter.digitsOnly,
                  LengthLimitingTextInputFormatter(3),
                ],
                style: theme.textTheme.bodyLarge,
                onChanged: (_) => _tried ? setState(() {}) : null,
                decoration: InputDecoration(
                  labelText: s.yourAge,
                  errorText: _tried ? _ageError() : null,
                ),
              )
            else
              TextField(
                key: const ValueKey('welcome-phone'),
                controller: _phone,
                keyboardType: TextInputType.phone,
                inputFormatters: [
                  FilteringTextInputFormatter.digitsOnly,
                  LengthLimitingTextInputFormatter(10),
                ],
                style: theme.textTheme.bodyLarge,
                onChanged: (_) => _tried ? setState(() {}) : null,
                decoration: InputDecoration(
                  labelText: s.yourPhone,
                  prefixText: '+91 ',
                  helperText: s.phoneWhyCaretaker,
                  helperMaxLines: 2,
                  helperStyle: theme.textTheme.bodySmall,
                  errorText: _tried ? _phoneError() : null,
                ),
              ),
            const SizedBox(height: 20),
            Card(
              child: SwitchListTile(
                key: const ValueKey('welcome-read-aloud'),
                value: _readAloud ?? state.voiceHelp,
                onChanged: (on) {
                  Haptics.tap();
                  setState(() => _readAloud = on);
                },
                contentPadding: const EdgeInsets.fromLTRB(20, 8, 16, 8),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(AppTheme.cardRadius),
                ),
                secondary: Icon(
                  Icons.record_voice_over_rounded,
                  color: scheme.primary,
                  size: 32,
                ),
                title: Text(s.readAloud, style: theme.textTheme.titleMedium),
                subtitle: Text(
                  s.readAloudWhy,
                  style: theme.textTheme.bodySmall,
                ),
              ),
            ),
            const SizedBox(height: 32),
            FilledButton(onPressed: _start, child: Text(s.start)),
          ],
        ),
      ),
    );
  }
}

class _Label extends StatelessWidget {
  const _Label(this.text);

  final String text;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(bottom: 10),
    child: Text(text, style: Theme.of(context).textTheme.titleMedium),
  );
}

import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:rapidrx/core/l10n/app_language.dart';
import 'package:rapidrx/features/onboarding/splash_screen.dart';
import 'package:rapidrx/features/patient/patient_home.dart';
import 'package:rapidrx/features/patient/prescriptions_screen.dart';

import 'support/golden_harness.dart';

const en = AppLanguage.en;
const hi = AppLanguage.hi;

void main() {
  Future<void> golden(
    WidgetTester tester,
    Widget screen,
    String name, {
    AppLanguage language = en,
    bool withState = false,
  }) async {
    usePhoneSurface(tester);
    final state = withState
        ? await freshState(
            language: language,
            values: const {'user_name': 'Ramesh'},
          )
        : null;
    await tester.pumpWidget(themed(screen, language: language, state: state));
    await precacheLogo(tester);
    await expectLater(
      find.byType(MaterialApp),
      matchesGoldenFile('goldens/$name.png'),
    );
    // Let any screen timers finish so the test ends clean.
    await tester.pumpWidget(const SizedBox());
  }

  group('onboarding goldens', () {
    testWidgets(
      'splash en',
      (t) => golden(
        t,
        SplashScreen(onDone: () {}, language: en),
        'onboarding_1_splash_en',
      ),
    );
    testWidgets(
      'splash hi',
      (t) => golden(
        t,
        SplashScreen(onDone: () {}, language: hi),
        'onboarding_2_splash_hi',
      ),
    );
  });

  group('patient goldens', () {
    testWidgets(
      'prescriptions empty hi',
      (t) => golden(
        t,
        const PrescriptionsScreen(),
        'patient_4_prescriptions_hi',
        language: hi,
      ),
    );
  });

  group('home behaviour', () {
    Future<void> openSettings(WidgetTester tester) async {
      for (var i = 0; i < 3; i++) {
        await tester.runAsync(() => Future<void>.delayed(Duration.zero));
        await tester.pump();
      }
      await tester.tap(find.byTooltip('Settings'));
      await tester.pumpAndSettle();
    }

    testWidgets('the demo link is gone when the demo tools are off', (
      tester,
    ) async {
      usePhoneSurface(tester);
      final state = await freshState();
      await tester.pumpWidget(
        themed(PatientHome(onRestart: () {}, demoTools: false), state: state),
      );
      await openSettings(tester);
      expect(find.text('Demo tools'), findsNothing);
    });

    testWidgets('the dose demo shows the alarm, and saves nothing', (
      tester,
    ) async {
      usePhoneSurface(tester);
      final state = await freshState();
      await tester.pumpWidget(
        themed(PatientHome(onRestart: () {}, demoTools: true), state: state),
      );
      await openSettings(tester);
      await tester.tap(find.text('Demo tools'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Show the alarm now'));
      await tester.pumpAndSettle();

      // An empty schedule: the clearly named demo medicine.
      expect(find.text('DEMO MEDICINE 500'), findsOneWidget);
      expect(find.text('Demo — nothing on this screen is saved'), findsOne);
      await tester.tap(find.text('Taken all'));
      await tester.pumpAndSettle();
      expect(find.text('Demo finished. Nothing was saved.'), findsOneWidget);
      expect(state.prefs.raw.getString('dose_logs'), isNull);
    });

    testWidgets('ringing the demo says where it works', (tester) async {
      usePhoneSurface(tester);
      final state = await freshState();
      await tester.pumpWidget(
        themed(PatientHome(onRestart: () {}, demoTools: true), state: state),
      );
      await openSettings(tester);
      await tester.tap(find.text('Demo tools'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Ring in 15 seconds'));
      await tester.pumpAndSettle();
      expect(
        find.text('Ringing only works in the Android app.'),
        findsOneWidget,
      );
    });
  });
}

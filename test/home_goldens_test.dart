import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:rapidrx/core/l10n/app_language.dart';
import 'package:rapidrx/core/storage/app_prefs.dart';
import 'package:rapidrx/domain/scheduled_medicine.dart';
import 'package:rapidrx/domain/sig.dart';
import 'package:rapidrx/features/doses/dose_log_store.dart';
import 'package:rapidrx/features/medicines/medicine_store.dart';
import 'package:rapidrx/features/onboarding/welcome_screen.dart';
import 'package:rapidrx/features/patient/patient_home.dart';

import 'support/fake_haptics.dart';
import 'support/golden_harness.dart';

const m = DoseSlot.morning;
const n = DoseSlot.night;

final monday = DateTime(2026, 9, 21);

ScheduledMedicine med(String id, String name, List<DoseSlot> slots) =>
    ScheduledMedicine(
      id: id,
      name: name,
      sig: Sig(slots: slots, food: FoodTiming.after, durationDays: 30),
      startDate: monday,
    );

final telma = med('telma-40', 'TELMA 40', [m]);
final glycomet = med('glycomet-500', 'GLYCOMET 500', [m, n]);

void main() {
  setUp(FakeHaptics.install);

  Future<void> shoot(WidgetTester t, String name) async {
    for (var i = 0; i < 5; i++) {
      await t.runAsync(() => Future<void>.delayed(Duration.zero));
      await t.pump(const Duration(milliseconds: 100));
    }
    await precacheLogo(t);
    await expectLater(
      find.byType(MaterialApp),
      matchesGoldenFile('goldens/$name.png'),
    );
  }

  for (final lang in AppLanguage.values) {
    testWidgets('welcome, ${lang.code}', (t) async {
      usePhoneSurface(t);
      final state = await freshState(language: lang);
      await t.pumpWidget(
        themed(
          WelcomeScreen(onDone: (_) {}),
          language: lang,
          state: state,
        ),
      );
      await shoot(t, 'home_1_welcome_${lang.code}');
    });
  }

  testWidgets('welcome, caretaker, with errors', (t) async {
    usePhoneSurface(t, size: const Size(412, 1100));
    final state = await freshState();
    await t.pumpWidget(themed(WelcomeScreen(onDone: (_) {}), state: state));
    await t.tap(find.text('Someone else'));
    await t.pump(const Duration(milliseconds: 500));
    await t.tap(find.text('Start'));
    await t.pump(const Duration(milliseconds: 500));
    await shoot(t, 'home_2_welcome_caretaker_en');
  });

  testWidgets('welcome collects a patient', (t) async {
    usePhoneSurface(t, size: const Size(412, 1100));
    final state = await freshState();
    WelcomeAnswers? got;
    await t.pumpWidget(
      themed(WelcomeScreen(onDone: (a) => got = a), state: state),
    );
    await t.enterText(find.byKey(const ValueKey('welcome-name')), 'Ramesh');
    await t.enterText(find.byKey(const ValueKey('welcome-age')), '68');
    await t.tap(find.text('Start'));
    await t.pump();
    expect(got?.role, AppRole.patient);
    expect(got?.name, 'Ramesh');
    expect(got?.age, 68);
  });

  Future<void> home(
    WidgetTester t,
    String name, {
    required DateTime now,
    AppLanguage lang = AppLanguage.en,
    bool withMeds = true,
  }) async {
    usePhoneSurface(t);
    final state = await freshState(
      language: lang,
      values: {'user_name': 'Ramesh', 'app_role': 'patient'},
    );
    if (withMeds) {
      final store = await MedicineStore.load();
      await store.approve(
        visitId: 'v1',
        approved: [glycomet, telma],
        at: monday,
        evidence: const ['doctor', 'bill'],
      );
      final logs = await DoseLogStore.load();
      for (var d = 0; d < now.weekday - 1; d++) {
        if (d == 2) continue; // Wednesday: missed.
        final day = monday.add(Duration(days: d));
        await logs.logTaken(
          date: day,
          slot: m,
          medicineIds: const ['glycomet-500', 'telma-40'],
          at: day,
        );
        await logs.logTaken(
          date: day,
          slot: n,
          medicineIds: const ['glycomet-500'],
          at: day,
        );
      }
    }
    await t.pumpWidget(
      themed(
        PatientHome(onRestart: () {}, clock: () => now, demoTools: false),
        language: lang,
        state: state,
      ),
    );
    await shoot(t, name);
  }

  testWidgets('home, empty', (t) async {
    await home(
      t,
      'home_3_today_empty_en',
      now: DateTime(2026, 9, 26, 8, 30),
      withMeds: false,
    );
  });

  testWidgets('home, dose due', (t) async {
    await home(t, 'home_4_today_due_en', now: DateTime(2026, 9, 26, 8, 30));
  });

  testWidgets('home, dose due, Hindi', (t) async {
    await home(
      t,
      'home_5_today_due_hi',
      now: DateTime(2026, 9, 26, 8, 30),
      lang: AppLanguage.hi,
    );
  });

  testWidgets('home, up next', (t) async {
    await home(t, 'home_6_today_next_en', now: DateTime(2026, 9, 26, 12, 0));
  });
}

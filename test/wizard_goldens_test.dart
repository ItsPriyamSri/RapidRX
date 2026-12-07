import 'package:cross_file/cross_file.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:rapidrx/core/l10n/app_language.dart';
import 'package:rapidrx/domain/mention.dart';
import 'package:rapidrx/domain/pharmacy_check.dart';
import 'package:rapidrx/domain/scheduled_medicine.dart';
import 'package:rapidrx/domain/sig.dart';
import 'package:rapidrx/features/doses/strip_photos_screen.dart';
import 'package:rapidrx/features/visit/visit.dart';
import 'package:rapidrx/features/wizard/input_pages.dart';
import 'package:rapidrx/features/wizard/wizard_controller.dart';
import 'package:rapidrx/features/wizard/wizard_models.dart';
import 'package:rapidrx/features/wizard/wizard_screen.dart';

import 'support/fake_haptics.dart';
import 'support/golden_harness.dart';
import 'support/recording_fakes.dart';
import 'support/wizard_fakes.dart';

/// Goldens driven by the real controller: every row on these screens is what
/// the parser, the gate, the medicine list and the merge engine produced.
void main() {
  Future<void> shootWidget(
    WidgetTester tester,
    Widget screen,
    String name, {
    AppLanguage language = AppLanguage.en,
    double height = 892,
  }) async {
    FakeHaptics.install();
    usePhoneSurface(tester, size: Size(412, height));
    await tester.pumpWidget(themed(screen, language: language));
    await tester.pump();
    await expectLater(
      find.byType(MaterialApp),
      matchesGoldenFile('goldens/$name.png'),
    );
    await tester.pumpWidget(const SizedBox());
  }

  Future<void> shoot(
    WidgetTester tester,
    VisitWizardController c,
    String name, {
    AppLanguage language = AppLanguage.en,
    double height = 892,
  }) => shootWidget(
    tester,
    WizardScreen(
      controller: c,
      consent: (_) async => true,
      photos: FakePhotos(const []),
    ),
    name,
    language: language,
    height: height,
  );

  const doctorSpeech =
      'Telma 40 subah khane ke baad. Glycomet 500 subah aur raat khane ke '
      'baad, ek mahina. Meftal SOS. Shelcal tab kabhi kabhi. Come back after '
      'ten days for review.';

  for (final lang in AppLanguage.values) {
    testWidgets('hub · empty · ${lang.code}', (t) async {
      await shoot(
        t,
        await wizard(),
        'flow_1_hub_empty_${lang.code}',
        language: lang,
      );
    });
  }

  testWidgets('hub · two added, prescription handwritten', (t) async {
    final c = await wizard();
    await c.markHandwritten();
    c.setWords(SourceKind.doctor, doctorSpeech);
    await c.addInputPhoto(XFile('bill.jpg'), PhotoLabel.bill);
    await shoot(t, c, 'flow_2_hub_ready_en');
  });

  for (final lang in AppLanguage.values) {
    testWidgets('voice · what the doctor said, checked · ${lang.code}', (
      t,
    ) async {
      final c = await wizard();
      c.setWords(SourceKind.doctor, doctorSpeech);
      c.refreshTakeaways(SourceKind.doctor);
      final page = VoiceInputPage(
        controller: c,
        who: SourceKind.doctor,
        dictation: FakeDictation(),
        audio: FakeAudio(),
        player: FakeClipPlayer(),
      );
      FakeHaptics.install();
      usePhoneSurface(t, size: const Size(412, 1100));
      await t.pumpWidget(themed(page, language: lang));
      await t.pump();
      await t.tap(find.byType(FilledButton).last); // Next → the check
      await t.pump();
      await expectLater(
        find.byType(MaterialApp),
        matchesGoldenFile('goldens/flow_3_voice_check_${lang.code}.png'),
      );
      await t.pumpWidget(const SizedBox());
    });
  }

  testWidgets('photo · a handwritten prescription is turned away', (t) async {
    final c = await wizard();
    FakeHaptics.install();
    usePhoneSurface(t);
    await t.pumpWidget(
      themed(
        PhotoInputPage(
          controller: c,
          label: PhotoLabel.prescription,
          photos: FakePhotos(const ['scrawl.jpg']),
        ),
      ),
    );
    await t.pump();
    await t.tap(find.byType(FilledButton).first); // camera
    await t.pumpAndSettle();
    expect(c.visit.photos, isEmpty);
    await expectLater(
      find.byType(MaterialApp),
      matchesGoldenFile('goldens/flow_4_photo_rejected_en.png'),
    );
  });

  testWidgets('verify · cards checked against the medicine list', (t) async {
    final c = await wizard(withDb: true);
    c.setWords(SourceKind.doctor, 'Telna 40 subah khane ke baad');
    await c.addInputPhoto(XFile('bill.jpg'), PhotoLabel.bill);
    await c.next();
    await shoot(t, c, 'flow_5_verify_en', height: 1500);
  });

  testWidgets('verify · cards with the sources disagreeing', (t) async {
    final c = await wizard(
      withDb: true,
      ocr: {
        'bill.jpg':
            '${billText.split('TOTAL').first}3 AMLONG 5 TAB  30 NOS  60.00',
        'rx.jpg': 'Rx\nTab Telma 40  1-0-0  p/c',
      },
    );
    c.setWords(SourceKind.doctor, 'Glycomet 500 BD p/c x 30 days. Meftal SOS.');
    c.refreshTakeaways(SourceKind.doctor);
    await c.addInputPhoto(XFile('bill.jpg'), PhotoLabel.bill);
    await c.addInputPhoto(XFile('rx.jpg'), PhotoLabel.prescription);
    await c.next();
    for (final r in c.rows) {
      if (c.canConfirm(r)) c.confirm(r);
    }
    await shoot(t, c, 'flow_6_verify_sources_en', height: 2000);
  });

  for (final lang in AppLanguage.values) {
    testWidgets('verify · the pharmacist\'s checklist · ${lang.code}', (
      t,
    ) async {
      final c = await wizard(withDb: true);
      c.setWords(
        SourceKind.chemist,
        'Telma 40 subah khane ke baad, BP ke liye',
      );
      await c.addInputPhoto(XFile('bill.jpg'), PhotoLabel.bill);
      await c.next();
      c.setVerifier(Verifier.pharmacist);
      c.setCaretakerNote('Sugar was high today');
      c.setNotePriority(NotePriority.high);
      await shoot(
        t,
        c,
        'flow_7_verify_pharmacist_${lang.code}',
        language: lang,
        height: 2400,
      );
    });
  }

  testWidgets('placement · your times, then approve', (t) async {
    final c = await wizard(withDb: true);
    await c.store.approve(
      visitId: 'old',
      approved: [
        ScheduledMedicine(
          id: 'telma-40',
          name: 'TELMA 40',
          sig: const Sig(slots: [DoseSlot.morning]),
          startDate: DateTime(2026, 9, 1),
        ),
      ],
    );
    c.setWords(SourceKind.doctor, 'Ecosprin 75 tab');
    c.refreshTakeaways(SourceKind.doctor);
    c.toggleTakeaway(SourceKind.doctor, 0);
    await c.addInputPhoto(XFile('bill.jpg'), PhotoLabel.bill);
    await c.addInputPhoto(XFile('rx.jpg'), PhotoLabel.prescription);
    await c.next();
    // The bill's 15 GLYCOMET against a 60-tablet course: the course stands.
    for (final q in c.questionsToAsk) {
      await c.answer(q, PharmacyChoice.a);
    }
    for (final r in c.rows) {
      if (!c.nameSettled(r)) c.keepAsWritten(r);
      if (!c.decisionOf(r).confirmed) c.confirm(r);
    }
    await c.next();
    expect(c.step, WizardStep.placement);
    await shoot(t, c, 'flow_8_placement_en', height: 1300);
  });

  for (final lang in AppLanguage.values) {
    testWidgets(
      'strips · front and back, one medicine at a time · ${lang.code}',
      (t) async {
        final c = await wizard();
        await shootWidget(
          t,
          StripPhotosScreen(
            medicines: [
              ScheduledMedicine(
                id: 'telma-40',
                name: 'TELMA',
                strength: '40',
                sig: const Sig(slots: [DoseSlot.morning]),
                startDate: DateTime(2026, 9, 1),
              ),
              ScheduledMedicine(
                id: 'glycomet',
                name: 'GLYCOMET 500 SR',
                sig: const Sig(slots: [DoseSlot.morning]),
                startDate: DateTime(2026, 9, 1),
              ),
            ],
            store: c.store,
            photos: FakePhotos(const []),
            media: FakeMedia(),
          ),
          'flow_9_strips_${lang.code}',
          language: lang,
        );
      },
    );
  }
}

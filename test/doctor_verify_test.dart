import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:rapidrx/domain/mention.dart';
import 'package:rapidrx/domain/merge_engine.dart';
import 'package:rapidrx/features/caregiver/caregiver_home.dart';
import 'package:rapidrx/features/doses/dose_log_store.dart';
import 'package:rapidrx/features/visit/visit.dart';
import 'package:rapidrx/features/wizard/wizard_controller.dart';
import 'package:rapidrx/features/wizard/wizard_models.dart';
import 'package:rapidrx/features/wizard/wizard_screen.dart';

import 'support/golden_harness.dart';
import 'support/wizard_fakes.dart';

const speech =
    'Telma 40 subah khane ke baad, BP ke liye. Shelcal raat ko. '
    'Come back after ten days for review.';

/// The doctor or the pharmacist checks each card after Next, point by point.
void main() {
  Future<VisitWizardController> atVerification() async {
    final c = await wizard();
    c.setWords(SourceKind.doctor, speech);
    c.refreshTakeaways(SourceKind.doctor);
    c.setWords(SourceKind.chemist, speech);
    c.refreshTakeaways(SourceKind.chemist);
    await c.next();
    expect(c.step, WizardStep.verify);
    return c;
  }

  MergedMedicine card(VisitWizardController c, String name) =>
      c.rows.firstWhere((r) => r.name.startsWith(name));

  void confirmAll(VisitWizardController c, MergedMedicine m) {
    for (final p in CheckPoint.values) {
      if (c.decisionOf(m).checks[p] == CheckState.unchecked) {
        c.setCheck(m, p, CheckState.confirmed);
      }
    }
  }

  test('me is the default; the choice is remembered on the visit', () async {
    final c = await atVerification();
    expect(c.verifier, Verifier.me);
    c.setVerifier(Verifier.pharmacist);
    expect(c.visit.verifiedBy, Verifier.pharmacist);
    expect(c.repository.loadDraft()!.verifiedBy, Verifier.pharmacist);
  });

  test('what was not heard starts as "not provided" — never a guess', () async {
    final c = await atVerification();
    final shelcal = c.decisionOf(card(c, 'SHELCAL')).checks;
    expect(shelcal[CheckPoint.food], CheckState.notProvided);
    expect(shelcal[CheckPoint.duration], CheckState.notProvided);
    expect(shelcal[CheckPoint.timing], CheckState.unchecked);
    expect(shelcal[CheckPoint.name], CheckState.unchecked);
  });

  test(
    'with a checklist, a card is confirmed only once every point is answered',
    () async {
      final c = await atVerification();
      final telma = card(c, 'TELMA');
      expect(c.canConfirm(telma), isTrue, reason: 'me: a tick is enough');
      c.setVerifier(Verifier.doctor);
      expect(c.canConfirm(telma), isFalse);
      confirmAll(c, telma);
      expect(c.canConfirm(telma), isTrue);
      c.setCheck(telma, CheckPoint.name, CheckState.notProvided);
      expect(
        c.canConfirm(telma),
        isFalse,
        reason: 'the name must be confirmed',
      );
    },
  );

  test('the caretaker note and its priority reach the record', () async {
    final c = await atVerification();
    c.setCaretakerNote('Sugar was high today, watch the evening dose');
    c.setNotePriority(NotePriority.high);
    for (final r in c.rows) {
      if (c.canConfirm(r)) {
        c.confirm(r);
      } else {
        c.leaveOut(r);
      }
    }
    await c.next();
    await c.approve();
    final record = c.store.records().single;
    expect(record.caretakerNote, startsWith('Sugar was high'));
    expect(record.notePriority, 'high');
  });

  group('screens', () {
    testWidgets('tapping Not provided marks the point', (tester) async {
      final c = await atVerification();
      c.setVerifier(Verifier.doctor);
      usePhoneSurface(tester, size: const Size(412, 1900));
      await tester.pumpWidget(
        themed(
          WizardScreen(
            controller: c,
            consent: (_) async => true,
            photos: FakePhotos(const []),
          ),
        ),
      );
      await tester.pump();
      // The first "Not provided" belongs to the first card's name point.
      await tester.tap(find.text('Not provided').first);
      await tester.pump();
      expect(
        c.decisionOf(c.rows.first).checks[CheckPoint.name],
        CheckState.notProvided,
      );
      await tester.pumpWidget(const SizedBox());
    });

    testWidgets('a High note is pinned to the top of the caretaker home', (
      tester,
    ) async {
      final c = await atVerification();
      c.setCaretakerNote('Sugar was high today');
      c.setNotePriority(NotePriority.high);
      await c.store.approve(
        visitId: 'v1',
        approved: const [],
        caretakerNote: 'Sugar was high today',
        notePriority: 'high',
      );
      await c.store.approve(
        visitId: 'v0',
        approved: const [],
        caretakerNote: 'Bought the new strip',
        notePriority: 'low',
      );
      usePhoneSurface(tester, size: const Size(412, 1400));
      final state = await freshState(values: const {'user_name': 'Ramesh'});
      await tester.pumpWidget(
        themed(
          CaregiverHome(
            onRestart: () {},
            store: c.store,
            logs: await DoseLogStore.load(),
          ),
          state: state,
        ),
      );
      await tester.pump();
      final high = tester.getTopLeft(find.text('Sugar was high today')).dy;
      final doses = tester.getTopLeft(find.text("Today's doses")).dy;
      final low = tester.getTopLeft(find.text('Bought the new strip')).dy;
      expect(high, lessThan(doses));
      expect(low, greaterThan(doses));
    });
  });
}

import 'package:cross_file/cross_file.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:rapidrx/domain/mention.dart';
import 'package:rapidrx/domain/merge_engine.dart';
import 'package:rapidrx/domain/pharmacy_check.dart';
import 'package:rapidrx/domain/placement_advisor.dart';
import 'package:rapidrx/domain/sig.dart';
import 'package:rapidrx/features/visit/visit.dart';
import 'package:rapidrx/features/wizard/wizard_controller.dart';
import 'package:rapidrx/features/wizard/wizard_models.dart';

import 'support/wizard_fakes.dart';

void main() {
  test('the whole visit, end to end, onto the schedule', () async {
    final c = await wizard(withDb: true);
    c.setWords(SourceKind.doctor, 'Telma chalu rakhiye, BP ke liye');
    c.refreshTakeaways(SourceKind.doctor);
    final telmaRow = c.takeaways(SourceKind.doctor).single;
    expect(telmaRow.name, 'Telma');
    // No time was said, so the row waits for a person — who ticks it.
    expect(telmaRow.ticked, isFalse);
    c.toggleTakeaway(SourceKind.doctor, 0);

    expect(
      await c.addInputPhoto(XFile('rx.jpg'), PhotoLabel.prescription),
      isNull,
    );
    expect(await c.addInputPhoto(XFile('bill.jpg'), PhotoLabel.bill), isNull);
    expect(c.inputsDone, 3);
    expect(c.foundBy(InputKind.bill), 2);

    await c.next(); // analysis → verify
    expect(c.step, WizardStep.verify);
    expect(c.rows.map((r) => r.name), ['TELMA 40', 'GLYCOMET 500 SR']);
    expect(c.rows.every((r) => r.verdict == Verdict.green), isTrue);
    expect(c.canGoNext, isFalse, reason: 'every card must be decided');
    // Both printed names are exact hits in the medicine list.
    expect(c.rows.map((r) => c.refOf(r)?.brand), ['Telma', 'Glycomet']);

    // The bill sold 15 GLYCOMET for a 60-tablet course: a person is asked,
    // and says the course is right (they will buy the rest).
    final question = c.questionsToAsk.single;
    expect(question.kind, PharmacyIssueKind.quantity);
    await c.answer(question, PharmacyChoice.a);
    for (final r in c.rows) {
      if (!c.decisionOf(r).confirmed) c.confirm(r);
    }
    expect(c.canGoNext, isTrue);

    await c.next(); // placement
    expect(
      c.placements.every((p) => p.reasons.contains(PlacementReason.kept)),
      isTrue,
    );
    final approved = await c.approve();
    expect(approved.map((m) => m.name), ['TELMA 40', 'GLYCOMET 500 SR']);
    expect(approved.map((m) => m.refId), ['telma', 'glycomet']);
    expect(c.store.active(), hasLength(2));
    expect(c.store.records().single.id, 'v1');
    expect(c.repository.loadDraft(), isNull, reason: 'draft cleared');
    expect(c.store.active().first.purpose, 'BP');
  });

  group('the hub', () {
    test('any two inputs unlock Next; one is not enough', () async {
      final c = await wizard();
      expect(c.canGoNext, isFalse);
      c.setWords(SourceKind.chemist, 'Telma 40 subah');
      expect(c.inputsDone, 1);
      expect(c.canGoNext, isFalse);
      await c.addInputPhoto(XFile('bill.jpg'), PhotoLabel.bill);
      expect(c.canGoNext, isTrue);
    });

    test('a handwritten prescription is skipped, and does not count', () async {
      final c = await wizard();
      await c.markHandwritten();
      expect(c.stateOf(InputKind.prescription), InputState.skippedHandwritten);
      expect(c.inputsDone, 0);
      c.setWords(SourceKind.doctor, 'Telma 40 subah');
      expect(c.canGoNext, isFalse);
    });

    test('a photo with no readable medicine on the prescription tile is '
        'turned away as handwriting, and nothing is kept', () async {
      final c = await wizard();
      expect(
        await c.addInputPhoto(XFile('scrawl.jpg'), PhotoLabel.prescription),
        PhotoRejection.handwritten,
      );
      expect(c.visit.photos, isEmpty);
      expect(c.stateOf(InputKind.prescription), InputState.empty);
    });

    test(
      'a holiday photo is not medical; a bill is not a prescription',
      () async {
        final c = await wizard();
        expect(
          await c.addInputPhoto(XFile('beach.jpg'), PhotoLabel.bill),
          PhotoRejection.notMedical,
        );
        expect(
          await c.addInputPhoto(XFile('bill.jpg'), PhotoLabel.prescription),
          PhotoRejection.wrongKind,
        );
        expect(c.visit.photos, isEmpty);
      },
    );

    test(
      'where photos cannot be read, the tile says so and keeps nothing',
      () async {
        final c = await wizard(ocrSupported: false);
        expect(
          await c.addInputPhoto(XFile('rx.jpg'), PhotoLabel.prescription),
          PhotoRejection.cannotRead,
        );
        expect(c.visit.photos, isEmpty);
      },
    );

    test('a printed prescription after "handwritten" replaces the skip, '
        'and a second photo replaces the first', () async {
      final c = await wizard();
      await c.markHandwritten();
      await c.addInputPhoto(XFile('rx.jpg'), PhotoLabel.prescription);
      await c.addInputPhoto(XFile('rx.jpg'), PhotoLabel.prescription);
      expect(c.stateOf(InputKind.prescription), InputState.done);
      expect(c.visit.photosOf(PhotoLabel.prescription), hasLength(1));
      expect(c.ocrReads, 2);
    });
  });

  test('an unticked takeaway never reaches the analysis', () async {
    final c = await wizard();
    c.setWords(SourceKind.doctor, 'Telma 40 subah. Shelcal raat ko.');
    c.refreshTakeaways(SourceKind.doctor);
    final rows = c.takeaways(SourceKind.doctor);
    expect(rows.map((r) => r.name), ['Telma 40', 'Shelcal']);
    c.toggleTakeaway(SourceKind.doctor, 1); // untick Shelcal
    await c.addInputPhoto(XFile('rx.jpg'), PhotoLabel.prescription);
    await c.next();
    expect(c.rows.map((r) => r.name), isNot(contains('SHELCAL')));
  });

  test('ticks and edits survive leaving the page and coming back', () async {
    final c = await wizard();
    c.setWords(SourceKind.doctor, 'Telma 40 subah');
    c.refreshTakeaways(SourceKind.doctor);
    c.editTakeaway(SourceKind.doctor, 0, 'Telma 40', 'raat ko');
    c.refreshTakeaways(SourceKind.doctor);
    expect(c.takeaways(SourceKind.doctor).single.sig.slots, [DoseSlot.night]);
  });

  test('advice from the doctor is a note, not a medicine', () async {
    final c = await wizard();
    c.setWords(
      SourceKind.doctor,
      'Telma 40 subah. Come back after ten days for review.',
    );
    c.refreshTakeaways(SourceKind.doctor);
    final rows = c.takeaways(SourceKind.doctor);
    expect(
      rows.where((r) => r.isNote).single.name,
      'Come back after ten days for review',
    );
    expect(rows.firstWhere((r) => !r.isNote).sig.durationDays, isNull);
  });

  group('verify', () {
    test(
      'a misheard name is never used as is: a person picks from the list',
      () async {
        final c = await wizard(withDb: true);
        c.setWords(SourceKind.doctor, 'Telna 40 subah');
        c.setWords(SourceKind.chemist, 'Telna 40 subah');
        await c.next();
        final row = c.rows.single;
        expect(c.nameSettled(row), isFalse);
        expect(c.canConfirm(row), isFalse);
        expect(c.matchesFor(row).first.ref.brand, 'Telma');

        c.pickRef(row, c.matchesFor(row).first.ref);
        expect(c.nameSettled(row), isTrue);
        expect(c.finalName(row), 'TELMA');
        c.confirm(row);
        await c.next();
        final approved = await c.approve();
        expect(approved.single.refId, 'telma');
      },
    );

    test('"keep as written" settles a name that is not in the list', () async {
      final c = await wizard(withDb: true);
      c.setWords(SourceKind.doctor, 'Zorblex 10 subah');
      c.setWords(SourceKind.chemist, 'Zorblex 10 subah');
      await c.next();
      final row = c.rows.single;
      expect(c.matchesFor(row), isEmpty);
      c.keepAsWritten(row);
      expect(c.canConfirm(row), isTrue);
    });

    test(
      'the pharmacist runs the checklist before a card can be confirmed',
      () async {
        final c = await wizard();
        c.setWords(SourceKind.doctor, 'Telma 40 subah');
        await c.addInputPhoto(XFile('bill.jpg'), PhotoLabel.bill);
        await c.next();
        c.setVerifier(Verifier.pharmacist);
        final telma = c.rows.firstWhere((r) => r.name == 'TELMA 40');
        expect(c.canConfirm(telma), isFalse);
        final checks = c.decisionOf(telma).checks;
        // Nothing about food was heard: it starts as "not provided".
        expect(checks[CheckPoint.food], CheckState.notProvided);
        for (final p in CheckPoint.values) {
          if (checks[p] == CheckState.unchecked) {
            c.setCheck(telma, p, CheckState.confirmed);
          }
        }
        expect(c.canConfirm(telma), isTrue);
      },
    );
  });

  group('a red card', () {
    late VisitWizardController c;
    late MergedMedicine telma;

    setUp(() async {
      c = await wizard(
        ocr: {'rx.jpg': 'Rx\nTab Telma 40  1-0-1', 'bill.jpg': billText},
      );
      c.setWords(SourceKind.doctor, 'Telma 40 sirf raat ko');
      await c.addInputPhoto(XFile('rx.jpg'), PhotoLabel.prescription);
      await c.addInputPhoto(XFile('bill.jpg'), PhotoLabel.bill);
      await c.next();
      telma = c.rows.firstWhere((r) => r.name == 'TELMA 40');
    });

    test('cannot be confirmed until a person picks a side', () {
      expect(telma.verdict, Verdict.red);
      expect(c.canConfirm(telma), isFalse);
      c.confirm(telma);
      expect(c.decisionOf(telma).confirmed, isFalse);
    });

    test('the side a person picks is what reaches the schedule', () {
      final doctor = telma.conflicts.first.sides.firstWhere(
        (m) => m.source == SourceKind.doctor,
      );
      c.choose(telma, doctor);
      expect(c.decisionOf(telma).confirmed, isTrue);
      expect(c.finalSig(telma).slots, [DoseSlot.night]);
    });

    test('a person\'s own fix beats every source', () {
      c.editRow(telma, 'TELMA 40', '1-0-0 after food');
      expect(c.finalSig(telma).slots, [DoseSlot.morning]);
      expect(c.finalSig(telma).food, FoodTiming.after);
    });

    test('a card left out stays off the schedule', () async {
      c.leaveOut(telma);
      for (final r in c.rows.where((r) => r != telma)) {
        c.confirm(r);
      }
      await c.next();
      expect(
        c.placements.map((p) => p.medicine.name),
        isNot(contains('TELMA 40')),
      );
    });
  });
}

import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:rapidrx/app.dart';
import 'package:rapidrx/core/storage/app_prefs.dart';
import 'package:rapidrx/features/health/pmjay_client.dart';
import 'package:rapidrx/features/pairing/pairing_code.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'support/golden_harness.dart';

void main() {
  setUp(() => SharedPreferences.setMockInitialValues({}));

  Future<AppPrefs> prefs() => AppPrefs.load();

  Future<void> tapText(WidgetTester tester, String text) async {
    await tester.ensureVisible(find.text(text));
    await tester.tap(find.text(text));
    await tester.pumpAndSettle();
  }

  Future<void> enter(WidgetTester tester, String value, {int at = 0}) async {
    await tester.enterText(find.byType(TextField).at(at), value);
    await tester.pump();
  }

  Widget app(AppPrefs p) => RapidRxApp(
    prefs: p,
    showSplash: false,
    stageDelay: const Duration(milliseconds: 10),
    pmjay: MockPmjayClient(delay: Duration.zero),
    enableSync: false,
  );

  testWidgets('one page in Hindi: name, age, read aloud → home', (
    tester,
  ) async {
    usePhoneSurface(tester, size: const Size(412, 1100));
    final p = await prefs();
    await tester.pumpWidget(app(p));
    await tester.pump();

    await tester.tap(find.text('हिं'));
    await tester.pumpAndSettle();
    expect(find.text('RapidRX में स्वागत है'), findsOneWidget);

    await tester.enterText(
      find.byKey(const ValueKey('welcome-name')),
      'Ramesh',
    );
    await tester.enterText(find.byKey(const ValueKey('welcome-age')), '64');
    await tester.tap(find.byKey(const ValueKey('welcome-read-aloud')));
    await tester.pump();
    await tapText(tester, 'शुरू करें');

    expect(p.language?.code, 'hi');
    expect(p.name, 'Ramesh');
    expect(p.age, 64);
    expect(p.role, AppRole.patient);
    expect(p.voiceHelp, isTrue);
    // No phone, no OTP, no PIN on the way in.
    expect(p.phoneNumber, isNull);
    expect(p.hasPin, isFalse);
    expect(find.text('आज'), findsWidgets);
  });

  testWidgets('Start with nothing filled in says what is missing', (
    tester,
  ) async {
    usePhoneSurface(tester, size: const Size(412, 1100));
    final p = await prefs();
    await tester.pumpWidget(app(p));
    await tester.pump();
    await tapText(tester, 'Start');
    expect(find.text('Please write your name'), findsOneWidget);
    expect(find.text('Please write your age'), findsOneWidget);
    expect(p.role, isNull);
  });

  group('a caretaker', () {
    final caretaker = <String, Object>{
      'app_language': 'en',
      'voice_help': false,
      'phone_number': '9812345678',
      'user_name': 'Sunita',
      'pin_hash': AppPrefs.hashPin('1111'),
    };

    testWidgets('Someone else → name, phone → QR → later → home', (
      tester,
    ) async {
      usePhoneSurface(tester, size: const Size(412, 1100));
      SharedPreferences.setMockInitialValues({});
      final p = await prefs();
      await tester.pumpWidget(app(p));
      await tester.pump();
      await tester.tap(find.text('Someone else'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Paid caretaker'));
      await tester.pumpAndSettle();
      expect(find.byKey(const ValueKey('welcome-age')), findsNothing);
      await tester.enterText(
        find.byKey(const ValueKey('welcome-name')),
        'Sunita',
      );
      await tester.enterText(
        find.byKey(const ValueKey('welcome-phone')),
        '9812345678',
      );
      await tapText(tester, 'Start');
      expect(p.role, AppRole.caregiver);
      expect(p.caretakerType, CaretakerType.commercial);
      expect(p.phoneNumber, '9812345678');
      expect(p.age, isNull);

      expect(find.text('Your caretaker QR code'), findsOneWidget);
      await tapText(tester, "I'll do this later");
      expect(p.caretakerPairLater, isTrue);
      expect(find.text('Not linked to a patient yet.'), findsOneWidget);
    });

    testWidgets("QR → the patient's code → linked, and home says so", (
      tester,
    ) async {
      usePhoneSurface(tester);
      SharedPreferences.setMockInitialValues({
        ...caretaker,
        'app_role': 'caregiver',
        'caretaker_type': 'commercial',
      });
      final p = await prefs();
      await tester.pumpWidget(app(p));
      await tester.pumpAndSettle();
      expect(find.text('Your caretaker QR code'), findsOneWidget);
      await tapText(tester, "Enter the patient's code");
      await enter(tester, 'Ramesh');
      await enter(tester, PairingCode.confirmationCode(p.caretakerId!), at: 1);
      await tapText(tester, 'Connect');
      expect(find.text('Caretaker connection successful'), findsOneWidget);
      expect(find.text('You are now linked to Ramesh.'), findsOneWidget);
      await tapText(tester, 'OK');
      expect(find.text('Linked to Ramesh'), findsOneWidget);
    });

    group('resume', () {
      Future<void> resumeAt(
        WidgetTester tester,
        Map<String, Object> values,
        String expected,
      ) async {
        usePhoneSurface(tester);
        SharedPreferences.setMockInitialValues({
          ...caretaker,
          'app_role': 'caregiver',
          ...values,
        });
        await tester.pumpWidget(app(await prefs()));
        await tester.pumpAndSettle();
        expect(find.text(expected), findsOneWidget);
      }

      testWidgets('no type yet → the welcome page', (t) async {
        await resumeAt(t, {}, 'Welcome to RapidRX');
      });

      testWidgets('a type, not linked → the QR code', (t) async {
        await resumeAt(t, {
          'caretaker_type': 'family',
        }, 'Your caretaker QR code');
      });

      testWidgets('"later" is never a trap → home', (t) async {
        await resumeAt(t, {
          'caretaker_type': 'family',
          'caretaker_pair_later': true,
        }, 'Not linked to a patient yet.');
      });

      testWidgets('linked → home', (t) async {
        await resumeAt(t, {
          'caretaker_type': 'family',
          'linked_patient':
              '{"name":"Ramesh","caretakerId":"K7Q2XMPA3B",'
              '"pairedAt":"2026-09-26T10:00:00.000"}',
        }, 'Linked to Ramesh');
      });
    });
  });

  group('resume', () {
    final base = <String, Object>{
      'app_language': 'en',
      'voice_help': false,
      'phone_number': '9876543210',
      'user_name': 'Ramesh',
      'pin_hash': AppPrefs.hashPin('1111'),
    };

    Future<void> resumeAt(
      WidgetTester tester,
      Map<String, Object> values,
      String expected,
    ) async {
      usePhoneSurface(tester);
      SharedPreferences.setMockInitialValues(values);
      await tester.pumpWidget(app(await prefs()));
      await tester.pumpAndSettle();
      expect(find.text(expected), findsOneWidget);
    }

    testWidgets('no name yet → the welcome page', (t) async {
      await resumeAt(
        t,
        {...base, 'app_role': 'patient'}..remove('user_name'),
        'Welcome to RapidRX',
      );
    });

    testWidgets('no role yet → the welcome page', (t) async {
      await resumeAt(t, base, 'Welcome to RapidRX');
    });

    testWidgets('a patient needs no phone, PIN or age → home', (t) async {
      await resumeAt(t, {
        'app_language': 'en',
        'user_name': 'Ramesh',
        'app_role': 'patient',
      }, 'Add your first prescription');
    });
  });

  test('the PIN is stored as a hash, never as itself', () async {
    final p = await prefs();
    await p.setPin('4321');
    final raw = (await SharedPreferences.getInstance()).getString('pin_hash');
    expect(raw, isNot(contains('4321')));
    expect(raw, hasLength(64));
    expect(p.checkPin('4321'), isTrue);
    expect(p.checkPin('1234'), isFalse);
  });

  test('forgetting who this is also forgets their health', () async {
    final p = await prefs();
    await p.setHealth(age: 64, heightCm: 165, ayushmanId: 'PMJ4K7Q2X');
    await p.clearIdentity();
    expect(p.age, isNull);
    expect(p.heightCm, isNull);
    expect(p.ayushmanId, isNull);
  });
}

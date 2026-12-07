import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:rapidrx/core/feedback/haptics.dart';
import 'package:rapidrx/core/feedback/pressable.dart';

import 'support/fake_haptics.dart';
import 'support/golden_harness.dart';

void main() {
  test('each word maps to one kind, and the switch silences all of them', () {
    final fake = FakeHaptics.install();
    Haptics.tap();
    Haptics.confirm();
    Haptics.error();
    Haptics.alarm();
    expect(fake.calls, HapticKind.values);

    Haptics.enabled = false;
    Haptics.confirm();
    expect(fake.calls, hasLength(4), reason: 'off means silent');
  });

  test('Haptics.on keeps a disabled button disabled', () {
    final fake = FakeHaptics.install();
    expect(Haptics.on(null), isNull);
    var ran = false;
    Haptics.on(() => ran = true, HapticKind.confirm)!();
    expect(ran, isTrue);
    expect(fake.calls, [HapticKind.confirm]);
  });

  test('the real motor path never throws in a test', () {
    Haptics.tap();
    Haptics.error();
  });

  testWidgets('a button taps once, and gives while pressed', (tester) async {
    final fake = FakeHaptics.install();
    var taps = 0;
    await tester.pumpWidget(
      themed(
        Scaffold(
          body: Pressable(
            child: FilledButton(
              onPressed: Haptics.on(() => taps++),
              child: const Text('Patient'),
            ),
          ),
        ),
      ),
    );
    double scale() =>
        tester.widget<AnimatedScale>(find.byType(AnimatedScale)).scale;
    expect(scale(), 1, reason: 'at rest nothing moves in a golden');

    final gesture = await tester.startGesture(
      tester.getCenter(find.text('Patient')),
    );
    await tester.pump();
    expect(scale(), .97);
    await gesture.up();
    await tester.pumpAndSettle();
    expect(scale(), 1);
    expect(taps, 1);
    expect(fake.calls, [HapticKind.tap]);
  });

  testWidgets('a disabled button neither gives nor buzzes', (tester) async {
    final fake = FakeHaptics.install();
    await tester.pumpWidget(
      themed(
        const Scaffold(
          body: Pressable(
            enabled: false,
            child: FilledButton(onPressed: null, child: Text('Patient')),
          ),
        ),
      ),
    );
    final gesture = await tester.startGesture(
      tester.getCenter(find.text('Patient')),
    );
    await tester.pump();
    expect(tester.widget<Pressable>(find.byType(Pressable)).enabled, isFalse);
    expect(tester.widget<AnimatedScale>(find.byType(AnimatedScale)).scale, 1);
    await gesture.up();
    expect(fake.calls, isEmpty);
  });
}

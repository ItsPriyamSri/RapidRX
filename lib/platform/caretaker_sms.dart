import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

import '../domain/reminder_planner.dart';

/// Hands the caretaker's +75 SMS alerts to the phone (Android only). The
/// phone checks the dose log itself when each one fires, so a slot taken in
/// the meantime sends nothing — even with the app closed.
abstract final class CaretakerSms {
  static const _channel = MethodChannel('rapidrx/caretaker_sms');

  static bool get _android =>
      !kIsWeb && defaultTargetPlatform == TargetPlatform.android;

  /// A full replace. False when nothing can be sent: no number, no
  /// permission, or not Android.
  static Future<bool> schedule(
    List<CaretakerAlert> alerts, {
    required String? phone,
    required String Function(CaretakerAlert) text,
  }) => _call('schedule', {
    'phone': phone,
    'alerts': [
      for (final a in alerts)
        {
          'id': a.slot.index,
          'at': a.at.millisecondsSinceEpoch,
          'key': a.key,
          'text': text(a),
        },
    ],
  });

  static Future<bool> canSend() => _call('canSend');

  /// Asked only once a caretaker is linked.
  static Future<bool> requestPermission() => _call('requestPermission');

  static Future<bool> _call(String method, [Object? args]) async {
    if (!_android) return false;
    try {
      return await _channel.invokeMethod<bool>(method, args) ?? false;
    } on MissingPluginException {
      return false; // the test runner, or a build without the channel
    } on PlatformException catch (e) {
      debugPrint('CaretakerSms.$method failed: ${e.code} ${e.message}');
      return false;
    }
  }
}

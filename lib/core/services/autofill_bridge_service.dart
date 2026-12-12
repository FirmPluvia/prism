import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

class AutofillBridgeService {
  static const MethodChannel _channel =
      MethodChannel('starx.app.prism/autofill');

  const AutofillBridgeService();

  static const AutofillBridgeService instance = AutofillBridgeService();

  bool get isSupported =>
      !kIsWeb && defaultTargetPlatform == TargetPlatform.android;

  Future<void> syncUnlockedAccounts(List<Map<String, String>> accounts) async {
    if (!isSupported) return;
    try {
      await _channel.invokeMethod<void>(
        'syncAccounts',
        <String, dynamic>{'accounts': accounts},
      );
    } catch (_) {}
  }

  Future<void> clearUnlockedAccounts() async {
    if (!isSupported) return;
    try {
      await _channel.invokeMethod<void>('clearAccounts');
    } catch (_) {}
  }

  Future<bool> isAutofillServiceEnabled() async {
    if (!isSupported) return false;
    try {
      final enabled =
          await _channel.invokeMethod<bool>('isAutofillServiceEnabled');
      return enabled ?? false;
    } catch (_) {
      return false;
    }
  }

  Future<void> openAutofillSettings() async {
    if (!isSupported) return;
    try {
      await _channel.invokeMethod<void>('openAutofillSettings');
    } catch (_) {}
  }
}

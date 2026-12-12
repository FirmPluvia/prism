import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

class ExpiryNotificationService {
  static const MethodChannel _channel =
      MethodChannel('starx.app.prism/notifications');

  final bool _supportedOverride;

  const ExpiryNotificationService({bool? supportedOverride})
      : _supportedOverride = supportedOverride ?? false;

  static const ExpiryNotificationService instance = ExpiryNotificationService();

  bool get isSupported =>
      _supportedOverride ||
      (!kIsWeb && defaultTargetPlatform == TargetPlatform.android);

  Future<bool> requestPermission() async {
    if (!isSupported) return false;
    try {
      final granted = await _channel.invokeMethod<bool>('requestPermission');
      return granted ?? false;
    } catch (_) {
      return false;
    }
  }

  Future<bool> showExpiryReminder({
    required int expiringCount,
    required String summary,
  }) async {
    if (!isSupported || expiringCount <= 0) return false;
    try {
      final shown = await _channel.invokeMethod<bool>(
        'showExpiryReminder',
        <String, dynamic>{
          'count': expiringCount,
          'summary': summary,
        },
      );
      return shown ?? false;
    } catch (_) {
      return false;
    }
  }
}

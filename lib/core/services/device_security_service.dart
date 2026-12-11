import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

class BiometricAvailability {
  final bool available;
  final bool strongAvailable;

  const BiometricAvailability({
    required this.available,
    required this.strongAvailable,
  });

  static const BiometricAvailability unavailable = BiometricAvailability(
    available: false,
    strongAvailable: false,
  );
}

class BiometricAuthResult {
  final bool ok;
  final String? secret;
  final bool cancelled;
  final bool invalidated;
  final String message;

  const BiometricAuthResult({
    required this.ok,
    this.secret,
    this.cancelled = false,
    this.invalidated = false,
    this.message = '',
  });
}

class DeviceSecurityService {
  static const MethodChannel _channel = MethodChannel('starx.app.prism/security');
  static final DeviceSecurityService instance = DeviceSecurityService();

  final Future<BiometricAvailability> Function()? availabilityLoader;
  final Future<bool> Function()? hasSecretLoader;
  final Future<BiometricAuthResult> Function(String secret)? enableHandler;
  final Future<BiometricAuthResult> Function()? authenticateHandler;
  final Future<void> Function()? disableHandler;
  final Future<void> Function(bool enabled)? screenProtectionHandler;

  const DeviceSecurityService({
    this.availabilityLoader,
    this.hasSecretLoader,
    this.enableHandler,
    this.authenticateHandler,
    this.disableHandler,
    this.screenProtectionHandler,
  });

  bool get isSupported {
    if (availabilityLoader != null) return true;
    return !kIsWeb && defaultTargetPlatform == TargetPlatform.android;
  }

  Future<BiometricAvailability> checkBiometricAvailability() async {
    final loader = availabilityLoader;
    if (loader != null) return loader();
    if (!isSupported) return BiometricAvailability.unavailable;

    try {
      final res = await _channel.invokeMapMethod<String, dynamic>(
        'checkBiometricAvailability',
      );
      if (res == null) return BiometricAvailability.unavailable;
      return BiometricAvailability(
        available: res['available'] == true,
        strongAvailable: res['strongAvailable'] == true,
      );
    } on MissingPluginException {
      return BiometricAvailability.unavailable;
    } on PlatformException {
      return BiometricAvailability.unavailable;
    }
  }

  Future<bool> hasBiometricSecret() async {
    final loader = hasSecretLoader;
    if (loader != null) return loader();
    if (!isSupported) return false;

    try {
      final res = await _channel.invokeMethod<bool>('hasBiometricSecret');
      return res == true;
    } on MissingPluginException {
      return false;
    } on PlatformException {
      return false;
    }
  }

  Future<BiometricAuthResult> enableBiometric({
    required String secret,
    String title = '开启生物识别解锁',
    String subtitle = '验证系统指纹或面容后即可快速解锁棱镜',
  }) async {
    final handler = enableHandler;
    if (handler != null) return handler(secret);
    if (!isSupported) {
      return const BiometricAuthResult(
        ok: false,
        message: '当前平台暂不支持系统生物识别',
      );
    }

    try {
      final res = await _channel.invokeMapMethod<String, dynamic>(
        'enableBiometric',
        <String, dynamic>{
          'secret': secret,
          'title': title,
          'subtitle': subtitle,
        },
      );
      if (res == null) {
        return const BiometricAuthResult(
          ok: false,
          message: '生物识别响应为空',
        );
      }
      return BiometricAuthResult(
        ok: res['ok'] == true,
        cancelled: res['cancelled'] == true,
        invalidated: res['invalidated'] == true,
        message: res['message']?.toString() ?? '',
      );
    } on MissingPluginException {
      return const BiometricAuthResult(
        ok: false,
        message: '系统生物识别通道未就绪',
      );
    } on PlatformException catch (e) {
      return BiometricAuthResult(
        ok: false,
        message: e.message ?? '开启生物识别失败',
      );
    }
  }

  Future<BiometricAuthResult> authenticateBiometric({
    String title = '解锁棱镜保险库',
    String subtitle = '请验证指纹或面容以解密访问',
  }) async {
    final handler = authenticateHandler;
    if (handler != null) return handler();
    if (!isSupported) {
      return const BiometricAuthResult(
        ok: false,
        message: '当前平台不支持生物识别解锁',
      );
    }

    try {
      final res = await _channel.invokeMapMethod<String, dynamic>(
        'authenticateBiometric',
        <String, dynamic>{
          'title': title,
          'subtitle': subtitle,
        },
      );
      if (res == null) {
        return const BiometricAuthResult(
          ok: false,
          message: '未获取到生物识别结果',
        );
      }
      return BiometricAuthResult(
        ok: res['ok'] == true,
        secret: res['secret']?.toString(),
        cancelled: res['cancelled'] == true,
        invalidated: res['invalidated'] == true,
        message: res['message']?.toString() ?? '',
      );
    } on MissingPluginException {
      return const BiometricAuthResult(
        ok: false,
        message: '生物识别通道未就绪',
      );
    } on PlatformException catch (e) {
      return BiometricAuthResult(
        ok: false,
        message: e.message ?? '生物识别验证失败',
      );
    }
  }

  Future<void> disableBiometric() async {
    final handler = disableHandler;
    if (handler != null) {
      await handler();
      return;
    }
    if (!isSupported) return;
    try {
      await _channel.invokeMethod<void>('disableBiometric');
    } on MissingPluginException {
      // ignore
    } on PlatformException {
      // ignore
    }
  }

  Future<void> setScreenProtection(bool enabled) async {
    final handler = screenProtectionHandler;
    if (handler != null) {
      await handler(enabled);
      return;
    }
    if (!isSupported) return;
    try {
      await _channel.invokeMethod<void>(
        'setScreenProtection',
        <String, dynamic>{'enabled': enabled},
      );
    } on MissingPluginException {
      // ignore
    } on PlatformException {
      // ignore
    }
  }

  Future<void> setPrivacyShieldConfig({
    required bool enabled,
    required bool isDark,
    required int backgroundArgb,
    required int primaryArgb,
  }) async {
    if (!isSupported) return;
    try {
      await _channel.invokeMethod<void>(
        'setPrivacyShieldConfig',
        <String, dynamic>{
          'enabled': enabled,
          'isDark': isDark,
          'backgroundArgb': backgroundArgb,
          'primaryArgb': primaryArgb,
        },
      );
    } on MissingPluginException {
      // ignore
    } on PlatformException {
      // ignore
    }
  }
}

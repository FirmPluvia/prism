import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

class InstalledAppInfo {
  final String packageName;
  final String appName;

  const InstalledAppInfo({
    required this.packageName,
    required this.appName,
  });
}

class InstalledAppsService {
  static const MethodChannel _channel =
      MethodChannel('starx.app.prism/installed_apps');

  static final InstalledAppsService instance = InstalledAppsService();

  final Future<List<InstalledAppInfo>> Function()? customAppsLoader;
  final Future<Uint8List?> Function(String packageName)? customIconLoader;

  List<InstalledAppInfo>? _cachedApps;
  final Map<String, Uint8List?> _iconCache = <String, Uint8List?>{};

  InstalledAppsService({
    this.customAppsLoader,
    this.customIconLoader,
  });

  bool get isSupported {
    if (customAppsLoader != null) return true;
    return !kIsWeb && defaultTargetPlatform == TargetPlatform.android;
  }

  Future<List<InstalledAppInfo>> listInstalledApps({
    bool forceRefresh = false,
  }) async {
    if (!forceRefresh && _cachedApps != null) {
      return _cachedApps!;
    }

    final loader = customAppsLoader;
    if (loader != null) {
      final apps = await loader();
      _cachedApps = apps;
      return apps;
    }

    if (!isSupported) {
      return const [];
    }

    try {
      final rawList = await _channel.invokeListMethod<Map<dynamic, dynamic>>(
        'getInstalledApps',
      );
      if (rawList == null) return const [];
      final apps = rawList
          .map((item) => InstalledAppInfo(
                packageName: item['packageName']?.toString() ?? '',
                appName: item['appName']?.toString() ?? '',
              ))
          .where((a) => a.packageName.isNotEmpty)
          .toList();
      _cachedApps = apps;
      return apps;
    } on MissingPluginException {
      return const [];
    } on PlatformException {
      return const [];
    }
  }

  Future<Uint8List?> getAppIconBytes(String packageName) async {
    if (packageName.isEmpty) return null;
    if (_iconCache.containsKey(packageName)) {
      return _iconCache[packageName];
    }

    final loader = customIconLoader;
    if (loader != null) {
      final bytes = await loader(packageName);
      _iconCache[packageName] = bytes;
      return bytes;
    }

    if (!isSupported) {
      return null;
    }

    try {
      final bytes = await _channel.invokeMethod<Uint8List>(
        'getAppIcon',
        <String, dynamic>{'packageName': packageName},
      );
      _iconCache[packageName] = bytes;
      return bytes;
    } on MissingPluginException {
      return null;
    } on PlatformException {
      return null;
    }
  }
}

import 'dart:convert';

import 'vault_storage_web.dart'
    if (dart.library.io) 'vault_storage_io.dart' as impl;

enum AppThemePreference {
  light('light', '简约白'),
  dark('dark', '暗夜模式'),
  system('system', '跟随系统');

  final String id;
  final String label;

  const AppThemePreference(this.id, this.label);

  static AppThemePreference fromId(String? id) {
    for (final v in values) {
      if (v.id == id) return v;
    }
    return AppThemePreference.light;
  }
}

class AppPreferences {
  final AppThemePreference theme;
  final int autoLockMinutes;
  final bool autoClearClipboard;
  final bool defaultPrivacyMask;
  final bool biometricAutoPrompt;
  final bool preventScreenshots;

  const AppPreferences({
    this.theme = AppThemePreference.light,
    this.autoLockMinutes = 5,
    this.autoClearClipboard = true,
    this.defaultPrivacyMask = true,
    this.biometricAutoPrompt = true,
    this.preventScreenshots = true,
  });

  AppPreferences copyWith({
    AppThemePreference? theme,
    int? autoLockMinutes,
    bool? autoClearClipboard,
    bool? defaultPrivacyMask,
    bool? biometricAutoPrompt,
    bool? preventScreenshots,
  }) {
    return AppPreferences(
      theme: theme ?? this.theme,
      autoLockMinutes: autoLockMinutes ?? this.autoLockMinutes,
      autoClearClipboard: autoClearClipboard ?? this.autoClearClipboard,
      defaultPrivacyMask: defaultPrivacyMask ?? this.defaultPrivacyMask,
      biometricAutoPrompt: biometricAutoPrompt ?? this.biometricAutoPrompt,
      preventScreenshots: preventScreenshots ?? this.preventScreenshots,
    );
  }

  Map<String, dynamic> toJson() => <String, dynamic>{
        'theme': theme.id,
        'autoLockMinutes': autoLockMinutes,
        'autoClearClipboard': autoClearClipboard,
        'defaultPrivacyMask': defaultPrivacyMask,
        'biometricAutoPrompt': biometricAutoPrompt,
        'preventScreenshots': preventScreenshots,
      };

  String toJsonString() => jsonEncode(toJson());

  factory AppPreferences.fromJson(Map<String, dynamic> json) {
    return AppPreferences(
      theme: AppThemePreference.fromId(json['theme'] as String?),
      autoLockMinutes: (json['autoLockMinutes'] as num?)?.toInt() ?? 5,
      autoClearClipboard: json['autoClearClipboard'] as bool? ?? true,
      defaultPrivacyMask: json['defaultPrivacyMask'] as bool? ?? true,
      biometricAutoPrompt: json['biometricAutoPrompt'] as bool? ?? true,
      preventScreenshots: json['preventScreenshots'] as bool? ?? true,
    );
  }

  factory AppPreferences.fromJsonString(String raw) {
    try {
      return AppPreferences.fromJson(jsonDecode(raw) as Map<String, dynamic>);
    } catch (_) {
      return const AppPreferences();
    }
  }
}

abstract class VaultStorage {
  Future<bool> hasVault();
  Future<String?> readEncryptedVault();
  Future<void> writeEncryptedVault(String payload);
  Future<void> createLocalSnapshot(String payload);
  Future<void> deleteVault();

  Future<String?> readEncryptedWebDavConfig();
  Future<void> writeEncryptedWebDavConfig(String? encryptedPayload);

  Future<AppPreferences> readAppPrefs();
  Future<void> writeAppPrefs(AppPreferences prefs);

  Future<String> getOrCreateDeviceId();
}

VaultStorage createVaultStorage() => impl.createPlatformVaultStorage();

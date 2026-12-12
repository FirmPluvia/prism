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

enum LiquidGlassPreference {
  off('off', '关闭'),
  standard('standard', '标准'),
  ultra('ultra', '极致');

  final String id;
  final String label;

  const LiquidGlassPreference(this.id, this.label);

  static LiquidGlassPreference fromId(String? id) {
    for (final v in values) {
      if (v.id == id) return v;
    }
    return LiquidGlassPreference.ultra;
  }
}

enum ColorStylePreference {
  vivid('vivid', '鲜明'),
  tinted('tinted', '微醺'),
  soft('soft', '柔和'),
  monochrome('monochrome', '极简灰');

  final String id;
  final String label;

  const ColorStylePreference(this.id, this.label);

  static ColorStylePreference fromId(String? id) {
    for (final v in values) {
      if (v.id == id) return v;
    }
    return ColorStylePreference.vivid;
  }
}

enum TabTransitionPreference {
  fade('fade', '柔和淡入'),
  slide('slide', '平滑动效'),
  none('none', '无动画');

  final String id;
  final String label;

  const TabTransitionPreference(this.id, this.label);

  static TabTransitionPreference fromId(String? id) {
    for (final v in values) {
      if (v.id == id) return v;
    }
    return TabTransitionPreference.fade;
  }
}

enum ThemePresetPreference {
  minimalDefault('minimalDefault', '简约默认'),
  cinnamoroll('cinnamoroll', '云朵苏打'),
  strawberrySouffle('strawberrySouffle', '草莓舒芙蕾'),
  blackberryKuromi('blackberryKuromi', '甜酷黑莓'),
  caramelPudding('caramelPudding', '焦糖布丁');

  final String id;
  final String label;

  const ThemePresetPreference(this.id, this.label);

  bool get isCartoon => this != ThemePresetPreference.minimalDefault;

  static ThemePresetPreference fromId(String? id) {
    for (final v in values) {
      if (v.id == id) return v;
    }
    return ThemePresetPreference.minimalDefault;
  }
}

class AppPreferences {
  final AppThemePreference theme;
  final LiquidGlassPreference liquidGlass;
  final int autoLockMinutes;
  final bool autoClearClipboard;
  final bool defaultPrivacyMask;
  final bool biometricAutoPrompt;
  final bool preventScreenshots;
  final bool pureBlack;
  final int primaryColorValue;
  final ColorStylePreference colorStyle;
  final bool floatingNavigationBar;
  final TabTransitionPreference tabAnimation;
  final double textScaleFactor;
  final bool expiryNotificationsEnabled;
  final ThemePresetPreference themePreset;

  const AppPreferences({
    this.theme = AppThemePreference.light,
    this.liquidGlass = LiquidGlassPreference.ultra,
    this.autoLockMinutes = 5,
    this.autoClearClipboard = true,
    this.defaultPrivacyMask = true,
    this.biometricAutoPrompt = true,
    this.preventScreenshots = false,
    this.pureBlack = false,
    this.primaryColorValue = 0xFF2563EB,
    this.colorStyle = ColorStylePreference.vivid,
    this.floatingNavigationBar = true,
    this.tabAnimation = TabTransitionPreference.fade,
    this.textScaleFactor = 1.0,
    this.expiryNotificationsEnabled = true,
    this.themePreset = ThemePresetPreference.minimalDefault,
  });

  AppPreferences copyWith({
    AppThemePreference? theme,
    LiquidGlassPreference? liquidGlass,
    int? autoLockMinutes,
    bool? autoClearClipboard,
    bool? defaultPrivacyMask,
    bool? biometricAutoPrompt,
    bool? preventScreenshots,
    bool? pureBlack,
    int? primaryColorValue,
    ColorStylePreference? colorStyle,
    bool? floatingNavigationBar,
    TabTransitionPreference? tabAnimation,
    double? textScaleFactor,
    bool? expiryNotificationsEnabled,
    ThemePresetPreference? themePreset,
  }) {
    return AppPreferences(
      theme: theme ?? this.theme,
      liquidGlass: liquidGlass ?? this.liquidGlass,
      autoLockMinutes: autoLockMinutes ?? this.autoLockMinutes,
      autoClearClipboard: autoClearClipboard ?? this.autoClearClipboard,
      defaultPrivacyMask: defaultPrivacyMask ?? this.defaultPrivacyMask,
      biometricAutoPrompt: biometricAutoPrompt ?? this.biometricAutoPrompt,
      preventScreenshots: preventScreenshots ?? this.preventScreenshots,
      pureBlack: pureBlack ?? this.pureBlack,
      primaryColorValue: primaryColorValue ?? this.primaryColorValue,
      colorStyle: colorStyle ?? this.colorStyle,
      floatingNavigationBar:
          floatingNavigationBar ?? this.floatingNavigationBar,
      tabAnimation: tabAnimation ?? this.tabAnimation,
      textScaleFactor: textScaleFactor ?? this.textScaleFactor,
      expiryNotificationsEnabled:
          expiryNotificationsEnabled ?? this.expiryNotificationsEnabled,
      themePreset: themePreset ?? this.themePreset,
    );
  }

  Map<String, dynamic> toJson() => <String, dynamic>{
        'theme': theme.id,
        'liquidGlass': liquidGlass.id,
        'autoLockMinutes': autoLockMinutes,
        'autoClearClipboard': autoClearClipboard,
        'defaultPrivacyMask': defaultPrivacyMask,
        'biometricAutoPrompt': biometricAutoPrompt,
        'preventScreenshots': preventScreenshots,
        'pureBlack': pureBlack,
        'primaryColorValue': primaryColorValue,
        'colorStyle': colorStyle.id,
        'floatingNavigationBar': floatingNavigationBar,
        'tabAnimation': tabAnimation.id,
        'textScaleFactor': textScaleFactor,
        'expiryNotificationsEnabled': expiryNotificationsEnabled,
        'themePreset': themePreset.id,
      };

  String toJsonString() => jsonEncode(toJson());

  factory AppPreferences.fromJson(Map<String, dynamic> json) {
    final scale = (json['textScaleFactor'] as num?)?.toDouble() ?? 1.0;
    return AppPreferences(
      theme: AppThemePreference.fromId(json['theme'] as String?),
      liquidGlass: LiquidGlassPreference.fromId(json['liquidGlass'] as String?),
      autoLockMinutes: (json['autoLockMinutes'] as num?)?.toInt() ?? 5,
      autoClearClipboard: json['autoClearClipboard'] as bool? ?? true,
      defaultPrivacyMask: json['defaultPrivacyMask'] as bool? ?? true,
      biometricAutoPrompt: json['biometricAutoPrompt'] as bool? ?? true,
      preventScreenshots: json['preventScreenshots'] as bool? ?? false,
      pureBlack: json['pureBlack'] as bool? ?? false,
      primaryColorValue:
          (json['primaryColorValue'] as num?)?.toInt() ?? 0xFF2563EB,
      colorStyle: ColorStylePreference.fromId(json['colorStyle'] as String?),
      floatingNavigationBar: json['floatingNavigationBar'] as bool? ?? true,
      tabAnimation:
          TabTransitionPreference.fromId(json['tabAnimation'] as String?),
      textScaleFactor: scale.clamp(0.85, 1.25).toDouble(),
      expiryNotificationsEnabled:
          json['expiryNotificationsEnabled'] as bool? ?? true,
      themePreset:
          ThemePresetPreference.fromId(json['themePreset'] as String?),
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

  Future<String?> readEncryptedAttachment(String attachmentId);
  Future<void> writeEncryptedAttachment(String attachmentId, String payload);
  Future<void> deleteEncryptedAttachment(String attachmentId);
  Future<List<String>> listAttachmentIds();

  Future<AppPreferences> readAppPrefs();
  Future<void> writeAppPrefs(AppPreferences prefs);

  Future<String> getOrCreateDeviceId();
}

VaultStorage createVaultStorage() => impl.createPlatformVaultStorage();

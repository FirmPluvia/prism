import 'package:flutter_test/flutter_test.dart';
import 'package:prism/core/models/asset_category.dart';
import 'package:prism/core/models/vault_item.dart';
import 'package:prism/core/models/webdav_config.dart';
import 'package:prism/core/storage/vault_storage.dart';

void main() {
  group('VaultItem custom icon serialization', () {
    final now = DateTime.utc(2026, 12, 11, 10, 0);

    test(
        'roundtrips customIconBase64, customIconPackage, customIconLabel, and presetIconKey',
        () {
      final item = VaultItem(
        id: 'app-1',
        category: AssetCategory.appIdentity,
        title: 'WeChat',
        customIconBase64: 'iVBORw0KGgo=',
        customIconPackage: 'com.tencent.mm',
        customIconLabel: '微信',
        presetIconKey: 'chat',
        createdAt: now,
        updatedAt: now,
      );

      final json = item.toJson();
      final decoded = VaultItem.fromJson(json);

      expect(decoded.customIconBase64, 'iVBORw0KGgo=');
      expect(decoded.customIconPackage, 'com.tencent.mm');
      expect(decoded.customIconLabel, '微信');
      expect(decoded.presetIconKey, 'chat');

      final cleared = decoded.copyWith(clearCustomIcon: true);
      expect(cleared.customIconBase64, isNull);
      expect(cleared.customIconPackage, isNull);
      expect(cleared.customIconLabel, isNull);
      expect(cleared.presetIconKey, isNull);
    });
  });

  group('WebDavConfig & AppPreferences defaults', () {
    test('WebDavConfig defaults enabled to false and gates isSyncEnabled', () {
      const cfg = WebDavConfig();
      expect(cfg.enabled, isFalse);
      expect(cfg.isSyncEnabled, isFalse);

      final withCredsDisabled = cfg.copyWith(
        username: 'user@example.com',
        password: 'secret',
      );
      expect(withCredsDisabled.isConfigured, isTrue);
      expect(withCredsDisabled.isSyncEnabled, isFalse);

      final withCredsEnabled = withCredsDisabled.copyWith(enabled: true);
      expect(withCredsEnabled.isSyncEnabled, isTrue);
    });

    test('AppPreferences defaults to light theme, ultra glass, and security protection',
        () {
      const prefs = AppPreferences();
      expect(prefs.theme, AppThemePreference.light);
      expect(prefs.liquidGlass, LiquidGlassPreference.ultra);
      expect(prefs.biometricAutoPrompt, isTrue);
      expect(prefs.preventScreenshots, isTrue);

      final decoded = AppPreferences.fromJsonString(prefs.toJsonString());
      expect(decoded.theme, AppThemePreference.light);
      expect(decoded.liquidGlass, LiquidGlassPreference.ultra);
      expect(decoded.biometricAutoPrompt, isTrue);
      expect(decoded.preventScreenshots, isTrue);

      final standardPrefs = prefs.copyWith(liquidGlass: LiquidGlassPreference.standard);
      expect(
        AppPreferences.fromJsonString(standardPrefs.toJsonString()).liquidGlass,
        LiquidGlassPreference.standard,
      );

      final offPrefs = prefs.copyWith(liquidGlass: LiquidGlassPreference.off);
      expect(
        AppPreferences.fromJsonString(offPrefs.toJsonString()).liquidGlass,
        LiquidGlassPreference.off,
      );
    });
  });
}

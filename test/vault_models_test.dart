import 'package:flutter_test/flutter_test.dart';
import 'package:prism/core/models/asset_category.dart';
import 'package:prism/core/models/asset_link.dart';
import 'package:prism/core/models/vault_item.dart';
import 'package:prism/core/storage/vault_storage.dart';

void main() {
  group('VaultItem & DeveloperKey serialization', () {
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

    test('roundtrips DeveloperKeyDetails, secretOf link, and context tokens', () {
      final devItem = VaultItem(
        id: 'dev-1',
        category: AssetCategory.developerKey,
        title: '阿里云 OSS 密钥',
        presetIconKey: 'terminal',
        details: const DeveloperKeyDetails(
          keyType: '云服务 AK/SK',
          provider: 'AlibabaCloud',
          environment: 'Production',
          endpoint: 'oss-cn-hangzhou.aliyuncs.com',
          accessKeyId: 'LTAI5tDemoKeyId',
          secretKey: 'super-secret-token-value',
          publicKey: 'ssh-ed25519 AAAATest',
          passphrase: 'CustomPassphrase#99',
          scopes: 'oss:PutObject, oss:GetObject',
          expiresAt: '2027-06-01',
        ).toMap(),
        createdAt: now,
        updatedAt: now,
      );

      final decoded = VaultItem.fromJson(devItem.toJson());
      expect(decoded.category, AssetCategory.developerKey);
      expect(decoded.developerKeyDetails.keyType, '云服务 AK/SK');
      expect(decoded.developerKeyDetails.provider, 'AlibabaCloud');
      expect(decoded.developerKeyDetails.environment, 'Production');
      expect(
        decoded.developerKeyDetails.endpoint,
        'oss-cn-hangzhou.aliyuncs.com',
      );
      expect(decoded.developerKeyDetails.accessKeyId, 'LTAI5tDemoKeyId');
      expect(decoded.developerKeyDetails.expiresAt, '2027-06-01');
      expect(decoded.primaryPassword, 'CustomPassphrase#99');
      expect(decoded.passwordContextTokens, contains('AlibabaCloud'));
      expect(
        decoded.passwordContextTokens,
        contains('oss-cn-hangzhou.aliyuncs.com'),
      );

      final link = AssetLink(
        id: 'link-dev-1',
        sourceId: 'dev-1',
        targetId: 'acc-1',
        relationType: LinkRelationType.secretOf,
        note: '云账号归属',
        createdAt: now,
        updatedAt: now,
      );
      final decodedLink = AssetLink.fromJson(link.toJson());
      expect(decodedLink.relationType, LinkRelationType.secretOf);
    });
  });

  group('AppPreferences defaults & FlClash appearance roundtrip', () {
    test('defaults to clean light theme, ultra glass, floating dock, and security',
        () {
      const prefs = AppPreferences();
      expect(prefs.theme, AppThemePreference.light);
      expect(prefs.liquidGlass, LiquidGlassPreference.ultra);
      expect(prefs.biometricAutoPrompt, isTrue);
      expect(prefs.preventScreenshots, isTrue);
      expect(prefs.pureBlack, isFalse);
      expect(prefs.primaryColorValue, 0xFF2563EB);
      expect(prefs.colorStyle, ColorStylePreference.vivid);
      expect(prefs.floatingNavigationBar, isTrue);
      expect(prefs.tabAnimation, TabTransitionPreference.fade);
      expect(prefs.textScaleFactor, 1.0);

      final decoded = AppPreferences.fromJsonString(prefs.toJsonString());
      expect(decoded.theme, AppThemePreference.light);
      expect(decoded.liquidGlass, LiquidGlassPreference.ultra);
      expect(decoded.pureBlack, isFalse);
      expect(decoded.primaryColorValue, 0xFF2563EB);
      expect(decoded.colorStyle, ColorStylePreference.vivid);
      expect(decoded.floatingNavigationBar, isTrue);
      expect(decoded.tabAnimation, TabTransitionPreference.fade);
      expect(decoded.textScaleFactor, 1.0);

      final custom = prefs.copyWith(
        theme: AppThemePreference.dark,
        liquidGlass: LiquidGlassPreference.standard,
        pureBlack: true,
        primaryColorValue: 0xFF7C3AED,
        colorStyle: ColorStylePreference.tinted,
        floatingNavigationBar: false,
        tabAnimation: TabTransitionPreference.slide,
        textScaleFactor: 1.1,
      );
      final roundtrip = AppPreferences.fromJsonString(custom.toJsonString());
      expect(roundtrip.theme, AppThemePreference.dark);
      expect(roundtrip.liquidGlass, LiquidGlassPreference.standard);
      expect(roundtrip.pureBlack, isTrue);
      expect(roundtrip.primaryColorValue, 0xFF7C3AED);
      expect(roundtrip.colorStyle, ColorStylePreference.tinted);
      expect(roundtrip.floatingNavigationBar, isFalse);
      expect(roundtrip.tabAnimation, TabTransitionPreference.slide);
      expect(roundtrip.textScaleFactor, closeTo(1.1, 0.001));
    });
  });
}

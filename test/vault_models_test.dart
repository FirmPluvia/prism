import 'package:flutter_test/flutter_test.dart';
import 'package:prism/core/models/asset_category.dart';
import 'package:prism/core/models/vault_item.dart';
import 'package:prism/core/models/webdav_config.dart';

void main() {
  group('VaultItem custom icon serialization', () {
    final now = DateTime.utc(2026, 12, 11, 10, 0);

    test('roundtrips customIconBase64, customIconPackage, and customIconLabel',
        () {
      final item = VaultItem(
        id: 'app-1',
        category: AssetCategory.appIdentity,
        title: 'WeChat',
        customIconBase64: 'iVBORw0KGgo=',
        customIconPackage: 'com.tencent.mm',
        customIconLabel: '微信',
        createdAt: now,
        updatedAt: now,
      );

      final json = item.toJson();
      final decoded = VaultItem.fromJson(json);

      expect(decoded.customIconBase64, 'iVBORw0KGgo=');
      expect(decoded.customIconPackage, 'com.tencent.mm');
      expect(decoded.customIconLabel, '微信');

      final cleared = decoded.copyWith(clearCustomIcon: true);
      expect(cleared.customIconBase64, isNull);
      expect(cleared.customIconPackage, isNull);
      expect(cleared.customIconLabel, isNull);
    });
  });

  group('WebDavConfig opt-in defaults', () {
    test('defaults enabled to false and gates isSyncEnabled', () {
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
  });
}

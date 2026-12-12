import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:prism/core/crypto/vault_crypto.dart';
import 'package:prism/core/models/asset_category.dart';
import 'package:prism/core/models/asset_link.dart';
import 'package:prism/core/models/vault_item.dart';
import 'package:prism/core/services/device_security_service.dart';
import 'package:prism/core/state/vault_controller.dart';
import 'package:prism/core/storage/vault_storage.dart';

class _MemStorage implements VaultStorage {
  String? vault;
  AppPreferences prefs = const AppPreferences();
  final Map<String, String> attachments = <String, String>{};

  @override
  Future<void> createLocalSnapshot(String payload) async {}

  @override
  Future<void> deleteVault() async {
    vault = null;
    attachments.clear();
  }

  @override
  Future<String?> readEncryptedAttachment(String attachmentId) async =>
      attachments[attachmentId];

  @override
  Future<void> writeEncryptedAttachment(
    String attachmentId,
    String payload,
  ) async {
    attachments[attachmentId] = payload;
  }

  @override
  Future<void> deleteEncryptedAttachment(String attachmentId) async {
    attachments.remove(attachmentId);
  }

  @override
  Future<List<String>> listAttachmentIds() async => attachments.keys.toList();

  @override
  Future<String> getOrCreateDeviceId() async => 'mem-device';

  @override
  Future<bool> hasVault() async => vault != null && vault!.isNotEmpty;

  @override
  Future<AppPreferences> readAppPrefs() async => prefs;

  @override
  Future<String?> readEncryptedVault() async => vault;

  @override
  Future<void> writeAppPrefs(AppPreferences next) async => prefs = next;

  @override
  Future<void> writeEncryptedVault(String payload) async => vault = payload;
}

void main() {
  group('VaultItem, DeveloperKey, IdentityDoc & Certificate serialization', () {
    final now = DateTime.utc(2026, 12, 11, 10, 0);

    test(
        'roundtrips customIconBase64, customIconPackage, customIconLabel, presetIconKey, and presetIconColorValue',
        () {
      final item = VaultItem(
        id: 'app-1',
        category: AssetCategory.account,
        title: 'WeChat',
        customIconBase64: 'iVBORw0KGgo=',
        customIconPackage: 'com.tencent.mm',
        customIconLabel: '微信',
        presetIconKey: 'chat',
        presetIconColorValue: 0xFF059669,
        createdAt: now,
        updatedAt: now,
      );

      final json = item.toJson();
      final decoded = VaultItem.fromJson(json);

      expect(decoded.customIconBase64, 'iVBORw0KGgo=');
      expect(decoded.customIconPackage, 'com.tencent.mm');
      expect(decoded.customIconLabel, '微信');
      expect(decoded.presetIconKey, 'chat');
      expect(decoded.presetIconColorValue, 0xFF059669);

      final cleared = decoded.copyWith(clearCustomIcon: true);
      expect(cleared.customIconBase64, isNull);
      expect(cleared.customIconPackage, isNull);
      expect(cleared.customIconLabel, isNull);
      expect(cleared.presetIconKey, isNull);
      expect(cleared.presetIconColorValue, isNull);

      expect(
        EsimDetails.fromMap(const {'simType': '普通 SIM'}).isPhysicalSim,
        isTrue,
      );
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

    test('roundtrips IdentityDoc, Certificate, and AssetAttachment', () {
      final docItem = VaultItem(
        id: 'doc-1',
        category: AssetCategory.identityDoc,
        title: '中国护照',
        details: const IdentityDocDetails(
          docType: '护照',
          docNumber: 'E12345678',
          holderName: '张三',
          nationality: 'CN',
          expiryDate: '2032-08-01',
        ).toMap(),
        attachments: [
          AssetAttachment(
            id: 'att-1',
            fileName: 'passport_front.jpg',
            mimeType: 'image/jpeg',
            sizeBytes: 1024,
            createdAt: now,
          ),
        ],
        createdAt: now,
        updatedAt: now,
      );

      final decodedDoc = VaultItem.fromJson(docItem.toJson());
      expect(decodedDoc.category, AssetCategory.identityDoc);
      expect(decodedDoc.identityDocDetails.docNumber, 'E12345678');
      expect(decodedDoc.attachments.length, 1);
      expect(decodedDoc.attachments.first.fileName, 'passport_front.jpg');

      final certItem = VaultItem(
        id: 'cert-1',
        category: AssetCategory.certificate,
        title: 'AWS SAA 认证',
        details: const CertificateDetails(
          certType: '职业资格证',
          certNumber: 'AWS-9988',
          issuer: 'Amazon Web Services',
          expiryDate: '2028-01-01',
        ).toMap(),
        createdAt: now,
        updatedAt: now,
      );

      final decodedCert = VaultItem.fromJson(certItem.toJson());
      expect(decodedCert.category, AssetCategory.certificate);
      expect(decodedCert.certificateDetails.issuer, 'Amazon Web Services');
    });
  });

  group('Separate encrypted attachment & ZIP export/import', () {
    test('exports and imports vault-only, images-only, and full ZIP backups',
        () async {
      final storage = _MemStorage();
      final ctrl = VaultController(
        storage: storage,
        crypto: const VaultCrypto(iterations: 1000, useIsolate: false),
        securityService: DeviceSecurityService(
          availabilityLoader: () async => BiometricAvailability.unavailable,
          hasSecretLoader: () async => false,
          disableHandler: () async {},
          screenProtectionHandler: (_) async {},
        ),
      );
      await ctrl.init();
      await ctrl.createVault('MasterPass#2026', loadSample: false);

      final rawBytes = Uint8List.fromList([137, 80, 78, 71, 13, 10, 26, 10]);
      final att = await ctrl.saveAttachment(
        rawBytes,
        fileName: 'id_scan.png',
        mimeType: 'image/png',
      );
      final now = DateTime.now().toUtc();
      await ctrl.upsertItem(
        VaultItem(
          id: 'doc-zip-1',
          category: AssetCategory.identityDoc,
          title: '身份证',
          attachments: [att],
          createdAt: now,
          updatedAt: now,
        ),
      );

      final fullZip = await ctrl.exportBackupZip(
        includeVault: true,
        includeAttachments: true,
      );
      final imagesOnlyZip = await ctrl.exportBackupZip(
        includeVault: false,
        includeAttachments: true,
      );

      // Wipe and restore full ZIP
      await ctrl.wipeLocalVault();
      expect(await storage.listAttachmentIds(), isEmpty);

      final fullMsg = await ctrl.importBackupZip(fullZip, 'MasterPass#2026');
      expect(fullMsg, contains('1 张加密图片'));
      expect(ctrl.activeItems.length, 1);
      final loaded = await ctrl.loadAttachmentBytes(att.id);
      expect(loaded, rawBytes);

      // Wipe attachments and restore images-only ZIP into unlocked vault
      await ctrl.deleteAttachmentFile(att.id);
      expect(await storage.listAttachmentIds(), isEmpty);
      final imgMsg = await ctrl.importBackupZip(
        imagesOnlyZip,
        'MasterPass#2026',
        importVault: false,
        importAttachments: true,
      );
      expect(imgMsg, contains('1 张加密图片'));
      expect(await ctrl.loadAttachmentBytes(att.id), rawBytes);
    });
  });

  group('AppPreferences defaults & FlClash appearance roundtrip', () {
    test('defaults to clean light theme, ultra glass, floating dock, and security',
        () {
      const prefs = AppPreferences();
      expect(prefs.theme, AppThemePreference.light);
      expect(prefs.liquidGlass, LiquidGlassPreference.ultra);
      expect(prefs.biometricAutoPrompt, isTrue);
      expect(prefs.preventScreenshots, isFalse);
      expect(prefs.pureBlack, isFalse);
      expect(prefs.primaryColorValue, 0xFF2563EB);
      expect(prefs.colorStyle, ColorStylePreference.vivid);
      expect(prefs.floatingNavigationBar, isTrue);
      expect(prefs.tabAnimation, TabTransitionPreference.fade);
      expect(prefs.textScaleFactor, 1.0);
      expect(prefs.expiryNotificationsEnabled, isTrue);
      expect(prefs.themePreset, ThemePresetPreference.minimalDefault);

      final decoded = AppPreferences.fromJsonString(prefs.toJsonString());
      expect(decoded.theme, AppThemePreference.light);
      expect(decoded.liquidGlass, LiquidGlassPreference.ultra);
      expect(decoded.pureBlack, isFalse);
      expect(decoded.primaryColorValue, 0xFF2563EB);
      expect(decoded.colorStyle, ColorStylePreference.vivid);
      expect(decoded.floatingNavigationBar, isTrue);
      expect(decoded.tabAnimation, TabTransitionPreference.fade);
      expect(decoded.textScaleFactor, 1.0);
      expect(decoded.expiryNotificationsEnabled, isTrue);
      expect(decoded.themePreset, ThemePresetPreference.minimalDefault);

      final custom = prefs.copyWith(
        theme: AppThemePreference.dark,
        liquidGlass: LiquidGlassPreference.standard,
        pureBlack: true,
        primaryColorValue: 0xFF7C3AED,
        colorStyle: ColorStylePreference.tinted,
        floatingNavigationBar: false,
        tabAnimation: TabTransitionPreference.slide,
        textScaleFactor: 1.1,
        expiryNotificationsEnabled: false,
        themePreset: ThemePresetPreference.cinnamoroll,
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
      expect(roundtrip.expiryNotificationsEnabled, isFalse);
      expect(roundtrip.themePreset, ThemePresetPreference.cinnamoroll);
    });
  });
}

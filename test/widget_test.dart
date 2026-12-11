import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:prism/app.dart';
import 'package:prism/core/crypto/vault_crypto.dart';
import 'package:prism/core/state/vault_controller.dart';
import 'package:prism/core/storage/vault_storage.dart';

class _InMemoryVaultStorage implements VaultStorage {
  String? _vault;
  String? _webdav;
  AppPreferences _prefs = const AppPreferences();

  @override
  Future<void> createLocalSnapshot(String payload) async {}

  @override
  Future<void> deleteVault() async {
    _vault = null;
  }

  @override
  Future<String> getOrCreateDeviceId() async => 'test-device-1';

  @override
  Future<bool> hasVault() async => _vault != null && _vault!.isNotEmpty;

  @override
  Future<AppPreferences> readAppPrefs() async => _prefs;

  @override
  Future<String?> readEncryptedVault() async => _vault;

  @override
  Future<String?> readEncryptedWebDavConfig() async => _webdav;

  @override
  Future<void> writeAppPrefs(AppPreferences prefs) async {
    _prefs = prefs;
  }

  @override
  Future<void> writeEncryptedVault(String payload) async {
    _vault = payload;
  }

  @override
  Future<void> writeEncryptedWebDavConfig(String? encryptedPayload) async {
    _webdav = encryptedPayload;
  }
}

void main() {
  testWidgets('Onboarding, unlock, add asset, and navigation work without overflow (mobile & desktop)',
      (WidgetTester tester) async {
    // 1. Mobile viewport (390x844)
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(() {
      tester.view.resetPhysicalSize();
      tester.view.resetDevicePixelRatio();
    });

    final storage = _InMemoryVaultStorage();
    final controller = VaultController(
      storage: storage,
      crypto: const VaultCrypto(iterations: 1000, useIsolate: false),
    );
    await controller.init();

    await tester.pumpWidget(PrismApp(controller: controller));
    await tester.pumpAndSettle();

    // Onboarding lock screen visible
    expect(find.text('棱镜 · Prism'), findsOneWidget);
    expect(find.text('创建并进入保险库'), findsOneWidget);

    // Enter master password & confirm
    final fields = find.byType(TextField);
    await tester.enterText(fields.at(0), 'PrismTest#2026');
    await tester.enterText(fields.at(1), 'PrismTest#2026');
    await tester.pump();

    await tester.tap(find.text('创建并进入保险库'));
    await tester.pumpAndSettle();

    // Should unlock into MainShell with sample assets visible
    expect(find.text('Google 主力邮箱'), findsOneWidget);
    expect(find.text('Giffgaff 英国保号 eSIM'), findsOneWidget);

    // Navigate to Graph tab, Tools tab, Settings tab cleanly
    await tester.tap(find.text('图谱'));
    await tester.pumpAndSettle();
    expect(find.text('全局脉络'), findsOneWidget);

    await tester.tap(find.text('安全工具'));
    await tester.pumpAndSettle();
    expect(find.text('保险库安全与保号体检'), findsOneWidget);

    await tester.tap(find.text('设置'));
    await tester.pumpAndSettle();
    expect(find.text('WebDAV 端到端加密同步'), findsOneWidget);

    // Navigate back to Vault and create a new asset
    await tester.tap(find.text('资产库'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('新增资产'));
    await tester.pumpAndSettle();

    await tester.enterText(
      find.widgetWithText(TextFormField, '资产名称 *'),
      'Cloudflare 域名账号',
    );
    await tester.tap(find.text('保存'));
    await tester.pumpAndSettle();

    expect(find.text('Cloudflare 域名账号'), findsOneWidget);

    // 2. Desktop viewport (1280x800) with NavigationRail
    tester.view.physicalSize = const Size(1280, 800);
    await tester.pumpAndSettle();
    expect(find.byType(NavigationRail), findsOneWidget);
    expect(find.text('Cloudflare 域名账号'), findsOneWidget);
  });
}

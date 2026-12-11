import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:prism/app.dart';
import 'package:prism/core/crypto/vault_crypto.dart';
import 'package:prism/core/services/device_security_service.dart';
import 'package:prism/core/state/vault_controller.dart';
import 'package:prism/core/storage/vault_storage.dart';
import 'package:prism/features/graph/graph_screen.dart';
import 'package:prism/widgets/prism_logo.dart';
import 'package:prism_ui/prism_ui.dart' as pui;

class _InMemoryVaultStorage implements VaultStorage {
  String? _vault;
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
  Future<void> writeAppPrefs(AppPreferences prefs) async {
    _prefs = prefs;
  }

  @override
  Future<void> writeEncryptedVault(String payload) async {
    _vault = payload;
  }
}

void main() {
  testWidgets(
      'Light theme default, zero WebDAV, DeveloperKey, FlClash nav toggle, Graph controls & Vault flow',
      (WidgetTester tester) async {
    // 1. Mobile viewport (390x844)
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(() {
      tester.view.resetPhysicalSize();
      tester.view.resetDevicePixelRatio();
    });

    final storage = _InMemoryVaultStorage();
    final unavailableSecurity = DeviceSecurityService(
      availabilityLoader: () async => BiometricAvailability.unavailable,
      hasSecretLoader: () async => false,
      disableHandler: () async {},
      screenProtectionHandler: (_) async {},
    );
    final controller = VaultController(
      storage: storage,
      crypto: const VaultCrypto(iterations: 1000, useIsolate: false),
      securityService: unavailableSecurity,
    );
    await controller.init();

    // Default theme must be light and Liquid Glass ultra
    expect(controller.themeMode, ThemeMode.light);
    expect(controller.prefs.liquidGlass, LiquidGlassPreference.ultra);
    expect(controller.prefs.floatingNavigationBar, isTrue);

    await tester.pumpWidget(PrismApp(controller: controller));
    await tester.pumpAndSettle();

    // Root LiquidGlassHost mounted
    expect(find.byType(pui.LiquidGlassHost), findsOneWidget);

    // Onboarding lock screen visible
    expect(find.text('棱镜 · Prism'), findsOneWidget);
    expect(find.text('创建并进入保险库'), findsOneWidget);

    // Enter strong master password & confirm
    final fields = find.byType(TextField);
    await tester.enterText(fields.at(0), 'VelvetK9#Falcon22');
    await tester.enterText(fields.at(1), 'VelvetK9#Falcon22');
    await tester.pump();

    await tester.tap(find.text('创建并进入保险库'));
    await tester.pumpAndSettle();

    // Should unlock into MainShell without PrismLogo in top bar and with floating NavigationDock
    expect(find.byType(PrismLogo), findsNothing);
    expect(find.byType(pui.NavigationDock), findsOneWidget);
    expect(find.text('Google 主力邮箱'), findsOneWidget);
    expect(find.text('Giffgaff 英国保号 eSIM'), findsOneWidget);
    expect(find.byIcon(Icons.sort_rounded), findsOneWidget);
    expect(find.byIcon(Icons.copy_rounded), findsWidgets);

    // Verify DeveloperKey sample item exists in vault list
    final vaultScrollable = find
        .byWidgetPredicate(
          (w) => w is Scrollable && w.axisDirection == AxisDirection.down,
        )
        .first;
    await tester.scrollUntilVisible(
      find.text('GitHub 部署 SSH 密钥'),
      240,
      scrollable: vaultScrollable,
    );
    expect(find.text('GitHub 部署 SSH 密钥'), findsOneWidget);

    // Navigate to Graph tab and verify aligned SegmentedControl & Relation label pill
    await tester.tap(find.text('图谱').first);
    await tester.pumpAndSettle();
    expect(find.byType(pui.SegmentedControl<GraphMode>), findsOneWidget);
    expect(find.text('全局脉络'), findsOneWidget);
    expect(find.text('焦点分析'), findsOneWidget);
    expect(find.text('关系标签'), findsOneWidget);
    expect(find.byIcon(Icons.fit_screen_rounded), findsOneWidget);

    await tester.tap(find.text('关系标签'));
    await tester.pumpAndSettle();
    expect(find.byIcon(Icons.label_off_outlined), findsOneWidget);

    // Navigate to Tools tab
    await tester.tap(find.text('安全工具').first);
    await tester.pumpAndSettle();
    expect(find.text('保险库安全与保号体检'), findsOneWidget);
    expect(find.textContaining('开发密钥'), findsWidgets);

    // Navigate to Settings tab: zero WebDAV, rich FlClash appearance controls, dual-mode bottom nav
    await tester.tap(find.text('设置').first);
    await tester.pumpAndSettle();
    expect(find.textContaining('WebDAV'), findsNothing);
    expect(find.text('外观与液态玻璃'), findsOneWidget);
    expect(find.text('纯黑暗夜模式 (AMOLED)'), findsOneWidget);
    expect(find.text('配色风格'), findsOneWidget);

    final settingsScrollable = find
        .byWidgetPredicate(
          (w) => w is Scrollable && w.axisDirection == AxisDirection.down,
        )
        .first;
    await tester.scrollUntilVisible(
      find.text('液态玻璃质感'),
      240,
      scrollable: settingsScrollable,
    );
    expect(find.text('液态玻璃质感'), findsOneWidget);

    await tester.scrollUntilVisible(
      find.text('底部导航栏样式'),
      80,
      scrollable: settingsScrollable,
    );
    expect(find.text('底部导航栏样式'), findsOneWidget);
    await tester.ensureVisible(find.text('经典停靠底栏'));
    await tester.pumpAndSettle();

    // Toggle docked NavigationBar on and back to floating NavigationDock
    await tester.tap(find.text('经典停靠底栏'));
    await tester.pumpAndSettle();
    expect(find.byType(pui.NavigationDock), findsNothing);
    expect(find.byType(pui.NavigationBar), findsOneWidget);

    await tester.ensureVisible(find.text('悬浮玻璃底栏'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('悬浮玻璃底栏'));
    await tester.pumpAndSettle();
    expect(find.byType(pui.NavigationDock), findsOneWidget);
    expect(find.byType(pui.NavigationBar), findsNothing);

    await tester.scrollUntilVisible(
      find.text('防截屏与多任务预览保护'),
      240,
      scrollable: settingsScrollable,
    );
    expect(find.text('防截屏与多任务预览保护'), findsOneWidget);

    // Navigate back to Vault and open editor (verify icon-only picker trigger & DeveloperKey chip)
    await tester.tap(find.text('资产库').first);
    await tester.pumpAndSettle();
    await tester.tap(find.text('新增资产'));
    await tester.pumpAndSettle();

    expect(find.text('开发密钥'), findsWidgets);
    expect(find.text('选择应用图标'), findsNothing);
    expect(find.byIcon(Icons.apps_rounded), findsWidgets);

    await tester.enterText(
      find.widgetWithText(TextFormField, '资产名称 *'),
      'Cloudflare 域名账号',
    );
    await tester.tap(find.text('保存'));
    await tester.pumpAndSettle();

    expect(find.text('Cloudflare 域名账号'), findsOneWidget);

    // 2. Desktop viewport (1280x800) with prism_ui NavigationSidebar
    tester.view.physicalSize = const Size(1280, 800);
    await tester.pumpAndSettle();
    expect(find.byType(pui.NavigationSidebar), findsOneWidget);
    expect(find.text('Cloudflare 域名账号'), findsOneWidget);
  });

  testWidgets('Biometric enable, manual lock suppression, and biometric unlock',
      (WidgetTester tester) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(() {
      tester.view.resetPhysicalSize();
      tester.view.resetDevicePixelRatio();
    });

    String? savedSecret;
    final storage = _InMemoryVaultStorage();
    final mockSecurity = DeviceSecurityService(
      availabilityLoader: () async => const BiometricAvailability(
        available: true,
        strongAvailable: true,
      ),
      hasSecretLoader: () async => savedSecret != null,
      enableHandler: (secret) async {
        savedSecret = secret;
        return const BiometricAuthResult(ok: true);
      },
      authenticateHandler: () async => BiometricAuthResult(
        ok: savedSecret != null,
        secret: savedSecret,
      ),
      disableHandler: () async {
        savedSecret = null;
      },
      screenProtectionHandler: (_) async {},
    );

    final controller = VaultController(
      storage: storage,
      crypto: const VaultCrypto(iterations: 1000, useIsolate: false),
      securityService: mockSecurity,
    );
    await controller.init();

    await tester.pumpWidget(PrismApp(controller: controller));
    await tester.pumpAndSettle();

    final fields = find.byType(TextField);
    await tester.enterText(fields.at(0), 'VelvetK9#Falcon22');
    await tester.enterText(fields.at(1), 'VelvetK9#Falcon22');
    await tester.pump();
    await tester.tap(find.text('创建并进入保险库'));
    await tester.pumpAndSettle();

    // First-time biometric opt-in dialog should appear cleanly in MainShell
    expect(find.text('开启生物识别解锁？'), findsOneWidget);
    await tester.tap(find.text('立即开启'));
    await tester.pumpAndSettle();
    expect(controller.biometricEnabled, isTrue);

    // Tap manual lock button in TopBar — must stay locked (not auto-bounce unlock)
    await tester.tap(find.byIcon(Icons.lock_outline_rounded));
    await tester.pumpAndSettle();
    expect(controller.isUnlocked, isFalse);
    expect(find.text('指纹 / 面容解锁'), findsOneWidget);

    // Tap biometric unlock button — should unlock vault
    await tester.tap(find.text('指纹 / 面容解锁'));
    await tester.pumpAndSettle();
    expect(controller.isUnlocked, isTrue);
    expect(find.text('Google 主力邮箱'), findsOneWidget);
  });
}

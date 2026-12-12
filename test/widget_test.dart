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
  final Map<String, String> _attachments = <String, String>{};

  @override
  Future<void> createLocalSnapshot(String payload) async {}

  @override
  Future<void> deleteVault() async {
    _vault = null;
    _attachments.clear();
  }

  @override
  Future<String?> readEncryptedAttachment(String attachmentId) async =>
      _attachments[attachmentId];

  @override
  Future<void> writeEncryptedAttachment(
    String attachmentId,
    String payload,
  ) async {
    _attachments[attachmentId] = payload;
  }

  @override
  Future<void> deleteEncryptedAttachment(String attachmentId) async {
    _attachments.remove(attachmentId);
  }

  @override
  Future<List<String>> listAttachmentIds() async =>
      _attachments.keys.toList();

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
      'Clean onboarding without sample switch, Settings sub-pages, 2FA page, quick-fill, background shield & nav toggle',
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

    expect(controller.themeMode, ThemeMode.light);
    expect(controller.prefs.liquidGlass, LiquidGlassPreference.ultra);
    expect(controller.prefs.floatingNavigationBar, isTrue);

    await tester.pumpWidget(PrismApp(controller: controller));
    await tester.pumpAndSettle();

    expect(find.byType(pui.LiquidGlassHost), findsOneWidget);
    expect(find.text('棱镜'), findsOneWidget);
    expect(find.text('创建并进入保险库'), findsOneWidget);
    // Sample data switch must NOT appear on onboarding screen
    expect(find.textContaining('预置演示资产'), findsNothing);

    final fields = find.byType(TextField);
    await tester.enterText(fields.at(0), 'VelvetK9#Falcon22');
    await tester.enterText(fields.at(1), 'VelvetK9#Falcon22');
    await tester.pump();

    await tester.tap(find.text('创建并进入保险库'));
    await tester.pumpAndSettle();

    // New vault starts empty without sample items
    expect(find.byType(PrismLogo), findsNothing);
    expect(find.byType(pui.NavigationDock), findsOneWidget);
    expect(controller.activeItems, isEmpty);

    // Background lifecycle should show privacy shield overlay and hide on resume
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.inactive);
    await tester.pump();
    expect(find.text('隐私保护已开启'), findsOneWidget);
    expect(find.byIcon(Icons.shield_rounded), findsOneWidget);

    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
    await tester.pumpAndSettle();
    expect(find.text('隐私保护已开启'), findsNothing);

    // Navigate to Settings tab -> verify multi-page structure & bottom sample button
    await tester.tap(find.text('设置').first);
    await tester.pumpAndSettle();
    expect(find.textContaining('WebDAV'), findsNothing);
    expect(find.text('外观与液态玻璃'), findsOneWidget);
    expect(find.text('安全与隐私策略'), findsOneWidget);
    expect(find.text('离线加密备份与恢复 (.prism)'), findsOneWidget);
    expect(find.text('关于棱镜'), findsOneWidget);
    expect(find.text('github.com/FirmPluvia/prism'), findsOneWidget);
    expect(find.text('示例数据'), findsOneWidget);

    // Toggle sample data ON, then OFF, then ON again from Settings bottom switch
    await tester.tap(find.text('示例数据'));
    await tester.pumpAndSettle();
    expect(controller.hasSampleData, isTrue);
    expect(controller.activeItems, isNotEmpty);

    await tester.tap(find.text('示例数据'));
    await tester.pumpAndSettle();
    expect(controller.hasSampleData, isFalse);
    expect(controller.activeItems, isEmpty);

    await tester.tap(find.text('示例数据'));
    await tester.pumpAndSettle();
    expect(controller.hasSampleData, isTrue);
    expect(controller.activeItems, isNotEmpty);

    // Open Appearance secondary page and test theme preset, nav bar + tab animation toggles
    await tester.tap(find.text('外观与液态玻璃'));
    await tester.pumpAndSettle();
    expect(find.text('主题预设'), findsOneWidget);
    expect(find.text('云朵苏打'), findsOneWidget);
    expect(find.text('草莓舒芙蕾'), findsOneWidget);
    expect(find.text('甜酷黑莓'), findsOneWidget);
    expect(find.text('焦糖布丁'), findsOneWidget);
    await tester.tap(find.text('云朵苏打'));
    await tester.pumpAndSettle();
    expect(controller.prefs.themePreset, ThemePresetPreference.cinnamoroll);
    await tester.tap(find.text('草莓舒芙蕾'));
    await tester.pumpAndSettle();
    expect(
      controller.prefs.themePreset,
      ThemePresetPreference.strawberrySouffle,
    );
    await tester.tap(find.text('简约默认'));
    await tester.pumpAndSettle();
    expect(controller.prefs.themePreset, ThemePresetPreference.minimalDefault);
    expect(find.text('纯黑暗夜模式 (AMOLED)'), findsOneWidget);
    expect(find.text('配色风格'), findsOneWidget);
    expect(find.text('液态玻璃质感'), findsOneWidget);
    expect(find.text('底部导航栏样式'), findsOneWidget);

    await tester.ensureVisible(find.text('平滑动效'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('平滑动效'));
    await tester.pumpAndSettle();
    expect(controller.prefs.tabAnimation, TabTransitionPreference.slide);

    await tester.ensureVisible(find.text('经典停靠底栏'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('经典停靠底栏'));
    await tester.pumpAndSettle();
    expect(controller.prefs.floatingNavigationBar, isFalse);

    // Return to Settings hub and verify docked NavigationBar is active
    await tester.pageBack();
    await tester.pumpAndSettle();
    expect(find.byType(pui.NavigationDock), findsNothing);
    expect(find.byType(pui.NavigationBar), findsOneWidget);

    // Switch back to floating dock
    await tester.tap(find.text('外观与液态玻璃'));
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.text('悬浮玻璃底栏'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('悬浮玻璃底栏'));
    await tester.pumpAndSettle();
    await tester.pageBack();
    await tester.pumpAndSettle();
    expect(find.byType(pui.NavigationDock), findsOneWidget);
    expect(find.byType(pui.NavigationBar), findsNothing);

    // Open Security secondary page
    await tester.tap(find.text('安全与隐私策略'));
    await tester.pumpAndSettle();
    expect(find.text('禁止系统截屏 (FLAG_SECURE)'), findsOneWidget);
    expect(find.text('本地到期与保号通知提醒'), findsOneWidget);
    expect(find.text('Android 系统自动填充服务'), findsOneWidget);
    await tester.pageBack();
    await tester.pumpAndSettle();

    // Navigate to Tools tab and open dedicated 2FA Authenticator page
    await tester.pump(const Duration(seconds: 5));
    await tester.pumpAndSettle();
    await tester.tap(find.text('安全工具').first);
    await tester.pumpAndSettle();
    expect(find.text('保险库安全与保号体检'), findsOneWidget);
    expect(find.text('2FA 动态验证码总览'), findsNothing);
    expect(find.text('进入 2FA 动态授权页'), findsOneWidget);

    await tester.tap(find.text('进入 2FA 动态授权页'));
    await tester.pumpAndSettle();
    expect(find.text('2FA 动态授权码'), findsOneWidget);
    await tester.pageBack();
    await tester.pumpAndSettle();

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

    // Navigate to Vault, verify DeveloperKey sample item, Trash/Batch buttons, and open editor
    await tester.tap(find.text('资产库').first);
    await tester.pumpAndSettle();
    expect(find.text('加载演示数据'), findsNothing);
    expect(find.byIcon(Icons.checklist_rounded), findsOneWidget);
    expect(find.byIcon(Icons.delete_outline_rounded), findsOneWidget);
    expect(find.text('Google 主力邮箱'), findsOneWidget);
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

    await tester.tap(find.text('新增资产'));
    await tester.pumpAndSettle();

    expect(find.text('快速模板（可选）'), findsNothing);
    expect(find.text('其他参数'), findsOneWidget);
    expect(find.byIcon(Icons.qr_code_scanner_rounded), findsOneWidget);
    expect(find.text('开发密钥'), findsWidgets);
    expect(find.text('证件'), findsWidgets);
    expect(find.text('证书'), findsWidgets);
    expect(find.text('选择应用图标'), findsNothing);
    expect(find.byIcon(Icons.apps_rounded), findsWidgets);
    // Quick-pick suffix icons for existing email and phone are available
    expect(find.byIcon(Icons.alternate_email_rounded), findsOneWidget);
    expect(find.byIcon(Icons.phone_iphone_rounded), findsOneWidget);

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

    expect(find.text('开启生物识别解锁？'), findsOneWidget);
    await tester.tap(find.text('立即开启'));
    await tester.pumpAndSettle();
    expect(controller.biometricEnabled, isTrue);

    await tester.tap(find.byIcon(Icons.lock_outline_rounded));
    await tester.pumpAndSettle();
    expect(controller.isUnlocked, isFalse);
    expect(find.text('指纹 / 面容解锁'), findsOneWidget);

    await tester.tap(find.text('指纹 / 面容解锁'));
    await tester.pumpAndSettle();
    expect(controller.isUnlocked, isTrue);
    expect(find.byType(pui.NavigationDock), findsOneWidget);
  });
}

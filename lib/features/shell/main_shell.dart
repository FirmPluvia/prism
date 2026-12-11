import 'package:material_ui/material_ui.dart';

import '../../core/state/vault_controller.dart';
import '../graph/graph_screen.dart';
import '../settings/settings_screen.dart';
import '../tools/tools_screen.dart';
import '../vault/vault_home_screen.dart';

class MainShell extends StatefulWidget {
  final VaultController controller;

  const MainShell({super.key, required this.controller});

  @override
  State<MainShell> createState() => _MainShellState();
}

class _MainShellState extends State<MainShell> {
  int _selectedIndex = 0;
  String? _graphFocusItemId;

  static const _titles = ['资产库', '关联图谱', '安全工具', '设置'];

  @override
  void initState() {
    super.initState();
    if (widget.controller.pendingBiometricPrompt) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) _maybeOfferBiometricSetup();
      });
    }
  }

  Future<void> _maybeOfferBiometricSetup() async {
    final ctrl = widget.controller;
    if (!ctrl.pendingBiometricPrompt) return;
    ctrl.clearPendingBiometricPrompt();
    if (!ctrl.biometricAvailable || ctrl.biometricEnabled) return;

    final enable = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        icon: const Icon(Icons.fingerprint_rounded, size: 34),
        title: const Text('开启生物识别解锁？'),
        content: const Text(
          '保险库已创建！是否立即绑定本机指纹或面容，下次打开时可一键快速解密（凭据受系统硬件密钥库保护）？',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: const Text('暂不开启'),
          ),
          FilledButton(
            onPressed: () => Navigator.of(ctx).pop(true),
            child: const Text('立即开启'),
          ),
        ],
      ),
    );

    if (enable != true || !mounted) return;
    final res = await ctrl.enableBiometricUnlock();
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          res.ok
              ? '已开启系统生物识别解锁'
              : (res.message.isNotEmpty ? res.message : '未能开启生物识别'),
        ),
      ),
    );
  }

  void _openGraphFocused(String itemId) {
    setState(() {
      _graphFocusItemId = itemId;
      _selectedIndex = 1;
    });
  }

  Future<void> _handleSyncPress() async {
    if (!widget.controller.webDavConfig.isConfigured) {
      setState(() => _selectedIndex = 3);
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('请先完善 WebDAV 服务器配置')),
      );
      return;
    }

    try {
      final summary = await widget.controller.syncWithWebDav();
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(summary)),
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('同步失败：$e')),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final ctrl = widget.controller;
    final width = MediaQuery.sizeOf(context).width;
    final isWide = width >= 840;
    final alertCount =
        ctrl.expiringEsims.length + ctrl.expiringBankCards.length;
    final scheme = Theme.of(context).colorScheme;

    final pages = [
      VaultHomeScreen(
        controller: ctrl,
        onOpenGraphForItem: _openGraphFocused,
      ),
      GraphScreen(
        controller: ctrl,
        initialFocusItemId: _graphFocusItemId,
      ),
      ToolsScreen(controller: ctrl),
      SettingsScreen(controller: ctrl),
    ];

    // Minimalist AppBar without top-left app icon
    final appBar = AppBar(
      titleSpacing: isWide ? 24 : 18,
      title: Text(
        _titles[_selectedIndex],
        overflow: TextOverflow.ellipsis,
        style: const TextStyle(
          fontWeight: FontWeight.w700,
          fontSize: 20,
          letterSpacing: -0.3,
        ),
      ),
      actions: [
        IconButton(
          tooltip: ctrl.privacyMaskEnabled ? '关闭隐私遮罩' : '开启隐私遮罩',
          onPressed: ctrl.togglePrivacyMask,
          icon: Icon(
            ctrl.privacyMaskEnabled
                ? Icons.visibility_off_outlined
                : Icons.visibility_outlined,
          ),
        ),
        if (ctrl.webDavConfig.enabled)
          IconButton(
            tooltip: 'WebDAV 同步',
            onPressed: ctrl.syncPhase == SyncPhase.syncing
                ? null
                : _handleSyncPress,
            icon: ctrl.syncPhase == SyncPhase.syncing
                ? const SizedBox(
                    width: 18,
                    height: 18,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  )
                : Icon(
                    ctrl.webDavConfig.isConfigured
                        ? Icons.cloud_sync_outlined
                        : Icons.cloud_queue_rounded,
                  ),
          ),
        IconButton(
          tooltip: '立即锁定保险库',
          onPressed: ctrl.lock,
          icon: const Icon(Icons.lock_outline_rounded),
        ),
        const SizedBox(width: 6),
      ],
    );

    if (isWide) {
      return Scaffold(
        appBar: appBar,
        body: Row(
          children: [
            NavigationRail(
              selectedIndex: _selectedIndex,
              onDestinationSelected: (i) => setState(() => _selectedIndex = i),
              labelType: NavigationRailLabelType.all,
              destinations: [
                const NavigationRailDestination(
                  icon: Icon(Icons.shield_outlined),
                  selectedIcon: Icon(Icons.shield_rounded),
                  label: Text('资产库'),
                ),
                const NavigationRailDestination(
                  icon: Icon(Icons.hub_outlined),
                  selectedIcon: Icon(Icons.hub_rounded),
                  label: Text('关联图谱'),
                ),
                NavigationRailDestination(
                  icon: Badge(
                    isLabelVisible: alertCount > 0,
                    label: Text('$alertCount'),
                    child: const Icon(Icons.health_and_safety_outlined),
                  ),
                  selectedIcon: Badge(
                    isLabelVisible: alertCount > 0,
                    label: Text('$alertCount'),
                    child: const Icon(Icons.health_and_safety_rounded),
                  ),
                  label: const Text('安全工具'),
                ),
                const NavigationRailDestination(
                  icon: Icon(Icons.tune_outlined),
                  selectedIcon: Icon(Icons.tune_rounded),
                  label: Text('设置'),
                ),
              ],
            ),
            VerticalDivider(width: 1, color: scheme.outline),
            Expanded(child: pages[_selectedIndex]),
          ],
        ),
      );
    }

    return Scaffold(
      appBar: appBar,
      body: pages[_selectedIndex],
      bottomNavigationBar: Container(
        decoration: BoxDecoration(
          border: Border(top: BorderSide(color: scheme.outline, width: 1)),
        ),
        child: NavigationBar(
          selectedIndex: _selectedIndex,
          onDestinationSelected: (i) => setState(() => _selectedIndex = i),
          destinations: [
            const NavigationDestination(
              icon: Icon(Icons.shield_outlined),
              selectedIcon: Icon(Icons.shield_rounded),
              label: '资产库',
            ),
            const NavigationDestination(
              icon: Icon(Icons.hub_outlined),
              selectedIcon: Icon(Icons.hub_rounded),
              label: '图谱',
            ),
            NavigationDestination(
              icon: Badge(
                isLabelVisible: alertCount > 0,
                label: Text('$alertCount'),
                child: const Icon(Icons.health_and_safety_outlined),
              ),
              selectedIcon: Badge(
                isLabelVisible: alertCount > 0,
                label: Text('$alertCount'),
                child: const Icon(Icons.health_and_safety_rounded),
              ),
              label: '安全工具',
            ),
            const NavigationDestination(
              icon: Icon(Icons.tune_outlined),
              selectedIcon: Icon(Icons.tune_rounded),
              label: '设置',
            ),
          ],
        ),
      ),
    );
  }
}

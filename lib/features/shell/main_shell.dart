import 'package:material_ui/material_ui.dart';
import 'package:prism_ui/prism_ui.dart' as pui;

import '../../core/constants/prism_ui_support.dart';
import '../../core/state/vault_controller.dart';
import '../../widgets/prism_glass_surface.dart';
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
  bool _sidebarExpanded = true;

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

  Widget _buildActionsCapsule(VaultController ctrl) {
    return PrismGlassSurface(
      variant: PrismGlassVariant.regular,
      elevated: true,
      child: Material(
        type: MaterialType.transparency,
        child: SizedBox(
          height: 40,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 4),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                IconButton(
                  tooltip: ctrl.privacyMaskEnabled ? '关闭隐私遮罩' : '开启隐私遮罩',
                  visualDensity: VisualDensity.compact,
                  onPressed: ctrl.togglePrivacyMask,
                  icon: Icon(
                    ctrl.privacyMaskEnabled
                        ? Icons.visibility_off_outlined
                        : Icons.visibility_outlined,
                    size: 20,
                  ),
                ),
                if (ctrl.webDavConfig.enabled)
                  IconButton(
                    tooltip: 'WebDAV 同步',
                    visualDensity: VisualDensity.compact,
                    onPressed: ctrl.syncPhase == SyncPhase.syncing
                        ? null
                        : _handleSyncPress,
                    icon: ctrl.syncPhase == SyncPhase.syncing
                        ? const SizedBox(
                            width: 17,
                            height: 17,
                            child: CircularProgressIndicator(strokeWidth: 2),
                          )
                        : Icon(
                            ctrl.webDavConfig.isConfigured
                                ? Icons.cloud_sync_outlined
                                : Icons.cloud_queue_rounded,
                            size: 20,
                          ),
                  ),
                IconButton(
                  tooltip: '立即锁定保险库',
                  visualDensity: VisualDensity.compact,
                  onPressed: ctrl.lock,
                  icon: const Icon(Icons.lock_outline_rounded, size: 20),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final ctrl = widget.controller;
    final width = MediaQuery.sizeOf(context).width;
    final isWide = width >= 840;
    final alertCount =
        ctrl.expiringEsims.length + ctrl.expiringBankCards.length;
    final scheme = Theme.of(context).colorScheme;
    final scaffoldBg = Theme.of(context).scaffoldBackgroundColor;

    final topInset =
        isWide ? 8.0 : MediaQuery.paddingOf(context).top + kToolbarHeight;
    final bottomInset =
        isWide ? 24.0 : pui.NavigationDock.insetOf(context);

    final pages = [
      VaultHomeScreen(
        controller: ctrl,
        onOpenGraphForItem: _openGraphFocused,
        topInset: topInset,
        bottomInset: bottomInset,
      ),
      GraphScreen(
        controller: ctrl,
        initialFocusItemId: _graphFocusItemId,
        topInset: topInset,
        bottomInset: bottomInset,
      ),
      ToolsScreen(
        controller: ctrl,
        topInset: topInset,
        bottomInset: bottomInset,
      ),
      SettingsScreen(
        controller: ctrl,
        topInset: topInset,
        bottomInset: bottomInset,
      ),
    ];

    final actionsCapsule = _buildActionsCapsule(ctrl);

    // Minimalist AppBar without top-left app icon
    final appBar = AppBar(
      backgroundColor: isWide ? scaffoldBg : Colors.transparent,
      elevation: 0,
      scrolledUnderElevation: 0,
      forceMaterialTransparency: !isWide,
      titleSpacing: isWide ? 24 : 18,
      title: Text(
        _titles[_selectedIndex],
        overflow: TextOverflow.ellipsis,
        style: const TextStyle(
          fontWeight: FontWeight.w800,
          fontSize: 22,
          letterSpacing: -0.4,
        ),
      ),
      actions: [
        actionsCapsule,
        const SizedBox(width: 12),
      ],
    );

    if (isWide) {
      return Scaffold(
        appBar: appBar,
        body: Row(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            pui.NavigationSidebar(
              selectedIndex: _selectedIndex,
              expanded: _sidebarExpanded,
              onToggle: () =>
                  setState(() => _sidebarExpanded = !_sidebarExpanded),
              onSelected: (i) => setState(() => _selectedIndex = i),
              destinations: [
                const pui.SidebarDestination(
                  glyph: PrismGlyphs.vault,
                  label: '资产库',
                ),
                const pui.SidebarDestination(
                  glyph: PrismGlyphs.graph,
                  label: '关联图谱',
                ),
                pui.SidebarDestination(
                  glyph: PrismGlyphs.tools(hasAlert: alertCount > 0),
                  label: alertCount > 0 ? '安全工具 ($alertCount)' : '安全工具',
                ),
                const pui.SidebarDestination(
                  glyph: PrismGlyphs.settings,
                  label: '设置',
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
      extendBodyBehindAppBar: true,
      appBar: appBar,
      body: Stack(
        children: [
          Positioned.fill(child: pages[_selectedIndex]),
          Positioned(
            top: 0,
            left: 0,
            right: 0,
            height: topInset + 14,
            child: IgnorePointer(
              child: DecoratedBox(
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                    colors: [
                      scaffoldBg.withValues(alpha: 0.90),
                      scaffoldBg.withValues(alpha: 0.55),
                      scaffoldBg.withValues(alpha: 0.0),
                    ],
                  ),
                ),
              ),
            ),
          ),
          Positioned(
            left: 0,
            right: 0,
            bottom: 0,
            child: pui.NavigationDock(
              selectedIndex: _selectedIndex,
              onSelected: (i) => setState(() => _selectedIndex = i),
              destinations: [
                const pui.NavigationDockDestination(
                  glyph: PrismGlyphs.vault,
                  label: '资产库',
                ),
                const pui.NavigationDockDestination(
                  glyph: PrismGlyphs.graph,
                  label: '图谱',
                ),
                pui.NavigationDockDestination(
                  glyph: PrismGlyphs.tools(hasAlert: alertCount > 0),
                  label: '安全工具',
                ),
                const pui.NavigationDockDestination(
                  glyph: PrismGlyphs.settings,
                  label: '设置',
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

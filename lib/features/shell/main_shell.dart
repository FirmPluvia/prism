import 'package:material_ui/material_ui.dart';
import 'package:prism_ui/icons/icons.dart' as pui_icons;
import 'package:prism_ui/prism_ui.dart' as pui;

import '../../core/constants/prism_ui_support.dart';
import '../../core/state/vault_controller.dart';
import '../../core/storage/vault_storage.dart';
import '../../widgets/cartoon_theme_decor.dart';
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
  int _previousIndex = 0;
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

  void _selectTab(int index) {
    if (index == _selectedIndex) return;
    setState(() {
      _previousIndex = _selectedIndex;
      _selectedIndex = index;
    });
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
      _previousIndex = _selectedIndex;
      _graphFocusItemId = itemId;
      _selectedIndex = 1;
    });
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
            padding: const EdgeInsets.symmetric(horizontal: 6),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                IconButton(
                  tooltip: ctrl.privacyMaskEnabled ? '关闭隐私遮罩' : '开启隐私遮罩',
                  visualDensity: VisualDensity.compact,
                  constraints: const BoxConstraints(
                    minWidth: 36,
                    minHeight: 36,
                  ),
                  padding: EdgeInsets.zero,
                  onPressed: ctrl.togglePrivacyMask,
                  icon: Icon(
                    ctrl.privacyMaskEnabled
                        ? Icons.visibility_off_outlined
                        : Icons.visibility_outlined,
                    size: 20,
                  ),
                ),
                const SizedBox(width: 2),
                IconButton(
                  tooltip: '立即锁定保险库',
                  visualDensity: VisualDensity.compact,
                  constraints: const BoxConstraints(
                    minWidth: 36,
                    minHeight: 36,
                  ),
                  padding: EdgeInsets.zero,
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

  Widget _buildAnimatedBody(
    Widget page,
    TabTransitionPreference tabAnimation,
  ) {
    final keyed = KeyedSubtree(
      key: ValueKey<int>(_selectedIndex),
      child: page,
    );
    switch (tabAnimation) {
      case TabTransitionPreference.none:
        return keyed;
      case TabTransitionPreference.fade:
        return AnimatedSwitcher(
          duration: const Duration(milliseconds: 260),
          switchInCurve: Curves.easeOutCubic,
          switchOutCurve: Curves.easeInCubic,
          child: keyed,
        );
      case TabTransitionPreference.slide:
        final isForward = _selectedIndex >= _previousIndex;
        return AnimatedSwitcher(
          duration: const Duration(milliseconds: 300),
          switchInCurve: Curves.easeOutCubic,
          switchOutCurve: Curves.easeInCubic,
          transitionBuilder: (child, animation) {
            final isIncoming = child.key == ValueKey<int>(_selectedIndex);
            final beginOffset = isIncoming
                ? Offset(isForward ? 0.22 : -0.22, 0)
                : Offset(isForward ? -0.10 : 0.10, 0);
            final slide = Tween<Offset>(
              begin: beginOffset,
              end: Offset.zero,
            ).animate(animation);
            return FadeTransition(
              opacity: animation,
              child: SlideTransition(
                position: slide,
                child: child,
              ),
            );
          },
          child: keyed,
        );
    }
  }

  @override
  Widget build(BuildContext context) {
    final ctrl = widget.controller;
    final prefs = ctrl.prefs;
    final width = MediaQuery.sizeOf(context).width;
    final isWide = width >= 840;
    final alertCount = ctrl.expiringEsims.length +
        ctrl.expiringBankCards.length +
        ctrl.expiringDeveloperKeys.length;
    final scheme = Theme.of(context).colorScheme;
    final scaffoldBg = Theme.of(context).scaffoldBackgroundColor;
    final statusBarTop = MediaQuery.paddingOf(context).top;

    final topInset = isWide ? 8.0 : statusBarTop + 58.0;
    final bottomInset = isWide
        ? 24.0
        : (prefs.floatingNavigationBar
            ? pui.NavigationDock.insetOf(context)
            : 20.0);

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
    final activeBody = _buildAnimatedBody(
      pages[_selectedIndex],
      prefs.tabAnimation,
    );

    if (isWide) {
      return Scaffold(
        appBar: AppBar(
          backgroundColor: scaffoldBg,
          elevation: 0,
          scrolledUnderElevation: 0,
          titleSpacing: 24,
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
            const SizedBox(width: 16),
          ],
        ),
        body: Row(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            pui.NavigationSidebar(
              selectedIndex: _selectedIndex,
              expanded: _sidebarExpanded,
              onToggle: () =>
                  setState(() => _sidebarExpanded = !_sidebarExpanded),
              onSelected: (i) => _selectTab(i),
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
            Expanded(child: activeBody),
          ],
        ),
      );
    }

    final dockedNavBar = prefs.floatingNavigationBar
        ? null
        : pui.NavigationBar(
            selectedIndex: _selectedIndex,
            onDestinationSelected: (i) => _selectTab(i),
            destinations: [
              pui.NavigationDestination(
                icon: pui_icons.GlyphIcon(
                  PrismGlyphs.vault,
                  fill: _selectedIndex == 0 ? 1 : 0,
                  size: 24,
                ),
                label: '资产库',
              ),
              pui.NavigationDestination(
                icon: pui_icons.GlyphIcon(
                  PrismGlyphs.graph,
                  fill: _selectedIndex == 1 ? 1 : 0,
                  size: 24,
                ),
                label: '图谱',
              ),
              pui.NavigationDestination(
                icon: pui_icons.GlyphIcon(
                  PrismGlyphs.tools(hasAlert: alertCount > 0),
                  fill: _selectedIndex == 2 ? 1 : 0,
                  size: 24,
                ),
                label: '安全工具',
              ),
              pui.NavigationDestination(
                icon: pui_icons.GlyphIcon(
                  PrismGlyphs.settings,
                  fill: _selectedIndex == 3 ? 1 : 0,
                  size: 24,
                ),
                label: '设置',
              ),
            ],
          );

    return Scaffold(
      bottomNavigationBar: dockedNavBar,
      body: Stack(
        children: [
          Positioned(
            top: statusBarTop + 68,
            left: 0,
            right: 0,
            bottom: 0,
            child: CartoonAmbientBackdrop(
              preset: prefs.themePreset,
              isDark: Theme.of(context).brightness == Brightness.dark,
            ),
          ),
          Positioned.fill(child: activeBody),
          Positioned(
            top: 0,
            left: 0,
            right: 0,
            child: _PrismTopBar(
              title: _titles[_selectedIndex],
              topPadding: statusBarTop,
              scaffoldBg: scaffoldBg,
              themePreset: prefs.themePreset,
              actions: actionsCapsule,
            ),
          ),
          if (prefs.floatingNavigationBar)
            Positioned(
              left: 0,
              right: 0,
              bottom: 0,
              child: pui.NavigationDock(
                selectedIndex: _selectedIndex,
                onSelected: (i) => _selectTab(i),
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

class _PrismTopBar extends StatelessWidget {
  final String title;
  final double topPadding;
  final Color scaffoldBg;
  final ThemePresetPreference themePreset;
  final Widget actions;

  const _PrismTopBar({
    required this.title,
    required this.topPadding,
    required this.scaffoldBg,
    required this.themePreset,
    required this.actions,
  });

  @override
  Widget build(BuildContext context) {
    final onSurface = Theme.of(context).colorScheme.onSurface;
    return Stack(
      children: [
        Positioned.fill(
          child: IgnorePointer(
            child: DecoratedBox(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  stops: const [0.0, 0.56, 0.84, 1.0],
                  colors: [
                    scaffoldBg,
                    scaffoldBg.withValues(alpha: 0.94),
                    scaffoldBg.withValues(alpha: 0.65),
                    scaffoldBg.withValues(alpha: 0.0),
                  ],
                ),
              ),
            ),
          ),
        ),
        Padding(
          padding: EdgeInsets.fromLTRB(20, topPadding + 6, 16, 14),
          child: Row(
            children: [
              if (themePreset.isCartoon) ...[
                CartoonMascotBadge(preset: themePreset, size: 32),
                const SizedBox(width: 10),
              ],
              Expanded(
                child: IgnorePointer(
                  child: AnimatedSwitcher(
                    duration: const Duration(milliseconds: 180),
                    layoutBuilder: (currentChild, previousChildren) => Stack(
                      alignment: Alignment.centerLeft,
                      children: [
                        ...previousChildren,
                        ?currentChild,
                      ],
                    ),
                    child: Text(
                      title,
                      key: ValueKey<String>(title),
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        color: onSurface,
                        fontSize: 24,
                        fontWeight: FontWeight.w800,
                        letterSpacing: -0.5,
                      ),
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 12),
              actions,
            ],
          ),
        ),
      ],
    );
  }
}

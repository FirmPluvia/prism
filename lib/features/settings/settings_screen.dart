import 'dart:convert';
import 'dart:typed_data';

import 'package:file_picker/file_picker.dart';
import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';
import 'package:prism_ui/prism_ui.dart' as pui;

import '../../core/constants/app_theme.dart';
import '../../core/crypto/vault_crypto.dart';
import '../../core/services/autofill_bridge_service.dart';
import '../../core/services/expiry_notification_service.dart';
import '../../core/state/vault_controller.dart';
import '../../core/storage/vault_storage.dart';
import '../../core/utils/clipboard_helper.dart';
import '../../widgets/cartoon_theme_decor.dart';

class SettingsScreen extends StatelessWidget {
  final VaultController controller;
  final double topInset;
  final double bottomInset;

  const SettingsScreen({
    super.key,
    required this.controller,
    this.topInset = 0,
    this.bottomInset = 24,
  });

  String _colorName(int colorValue) {
    for (final preset in PrismTheme.presetSeedColors) {
      if (preset.value == colorValue) return preset.label;
    }
    return '自定义';
  }

  @override
  Widget build(BuildContext context) {
    final ctrl = controller;
    final prefs = ctrl.prefs;
    final scheme = Theme.of(context).colorScheme;

    final appearanceSummary = [
      prefs.theme.label,
      _colorName(prefs.primaryColorValue),
      '玻璃:${prefs.liquidGlass.label}',
      prefs.floatingNavigationBar ? '悬浮底栏' : '停靠底栏',
      prefs.tabAnimation.label,
    ].join(' · ');

    final securitySummary = [
      prefs.autoLockMinutes == 0
          ? '不自动锁定'
          : '${prefs.autoLockMinutes} 分钟自动锁定',
      if (ctrl.biometricEnabled) '生物识别已开启',
      if (prefs.preventScreenshots) '防截屏保护',
    ].join(' · ');

    return ListView(
      padding: EdgeInsets.fromLTRB(
        16,
        topInset + 8,
        16,
        bottomInset + 28,
      ),
      children: [
        Card(
          child: Column(
            children: [
              _SettingsNavTile(
                icon: Icons.palette_outlined,
                iconColor: scheme.primary,
                title: '外观与液态玻璃',
                subtitle: appearanceSummary,
                onTap: () => Navigator.of(context).push(
                  MaterialPageRoute(
                    builder: (_) => AppearanceSettingsScreen(controller: ctrl),
                  ),
                ),
              ),
              Divider(height: 1, indent: 68, color: scheme.outlineVariant),
              _SettingsNavTile(
                icon: Icons.security_update_good_outlined,
                iconColor: PrismColors.emeraldAccent,
                title: '安全与隐私策略',
                subtitle: securitySummary,
                onTap: () => Navigator.of(context).push(
                  MaterialPageRoute(
                    builder: (_) => SecuritySettingsScreen(controller: ctrl),
                  ),
                ),
              ),
              Divider(height: 1, indent: 68, color: scheme.outlineVariant),
              _SettingsNavTile(
                icon: Icons.backup_outlined,
                iconColor: PrismColors.cyanAccent,
                title: '离线加密备份与恢复 (.prism)',
                subtitle: '纯本地零网络端到端加密备份、导入与合并',
                onTap: () => Navigator.of(context).push(
                  MaterialPageRoute(
                    builder: (_) => BackupSettingsScreen(controller: ctrl),
                  ),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 14),
        Card(
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Row(
              children: [
                Container(
                  width: 40,
                  height: 40,
                  decoration: BoxDecoration(
                    color: scheme.primary.withValues(alpha: 0.11),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Icon(
                    Icons.verified_user_outlined,
                    color: scheme.primary,
                    size: 21,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        '纯本地零网络加密保险库',
                        style: TextStyle(
                          fontSize: 14.5,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        'rev #${ctrl.document?.revision ?? 1} · ${ctrl.activeItems.length} 项资产 · ${ctrl.activeLinks.length} 条关联',
                        style: TextStyle(
                          fontSize: 12.5,
                          color: scheme.onSurfaceVariant,
                        ),
                      ),
                    ],
                  ),
                ),
                CartoonStickerPill(preset: prefs.themePreset),
              ],
            ),
          ),
        ),
        const SizedBox(height: 14),
        Card(
          child: Column(
            children: [
              ListTile(
                leading: Container(
                  width: 38,
                  height: 38,
                  decoration: BoxDecoration(
                    color: scheme.primary.withValues(alpha: 0.11),
                    borderRadius: BorderRadius.circular(11),
                  ),
                  child: Icon(
                    Icons.info_outline_rounded,
                    color: scheme.primary,
                    size: 20,
                  ),
                ),
                title: const Text(
                  '关于棱镜',
                  style: TextStyle(fontWeight: FontWeight.w700, fontSize: 14.5),
                ),
                subtitle: Text(
                  '版本 v1.0.0+1 · 纯本地零网络加密保险库',
                  style: TextStyle(
                    fontSize: 12.5,
                    color: scheme.onSurfaceVariant,
                  ),
                ),
              ),
              Divider(height: 1, indent: 68, color: scheme.outlineVariant),
              ListTile(
                leading: const SizedBox(
                  width: 38,
                  child: Icon(Icons.code_rounded, size: 20),
                ),
                title: const Text(
                  '开源仓库',
                  style: TextStyle(fontWeight: FontWeight.w600, fontSize: 14),
                ),
                subtitle: Text(
                  'github.com/FirmPluvia/prism',
                  style: TextStyle(
                    fontSize: 12.5,
                    color: scheme.onSurfaceVariant,
                  ),
                ),
                trailing: const Icon(Icons.copy_rounded, size: 17),
                onTap: () => ClipboardHelper.copyText(
                  context,
                  label: '仓库地址',
                  value: 'https://github.com/FirmPluvia/prism',
                  isSensitive: false,
                  autoClear: false,
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 14),
        Card(
          child: SwitchListTile(
            secondary: const Icon(Icons.auto_awesome_outlined),
            title: const Text('示例数据'),
            subtitle: Text(
              ctrl.hasSampleData ? '已开启示例资产' : '按需开启体验',
            ),
            value: ctrl.hasSampleData,
            onChanged: (enabled) async {
              if (enabled) {
                await ctrl.loadSampleData();
                if (!context.mounted) return;
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(content: Text('已开启示例数据')),
                );
              } else {
                await ctrl.clearSampleData();
                if (!context.mounted) return;
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(content: Text('已关闭示例数据')),
                );
              }
            },
          ),
        ),
      ],
    );
  }
}

class _SettingsNavTile extends StatelessWidget {
  final IconData icon;
  final Color iconColor;
  final String title;
  final String subtitle;
  final VoidCallback onTap;

  const _SettingsNavTile({
    required this.icon,
    required this.iconColor,
    required this.title,
    required this.subtitle,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return InkWell(
      borderRadius: BorderRadius.circular(18),
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
        child: Row(
          children: [
            Container(
              width: 40,
              height: 40,
              decoration: BoxDecoration(
                color: iconColor.withValues(alpha: 0.12),
                borderRadius: BorderRadius.circular(12),
              ),
              child: Icon(icon, color: iconColor, size: 21),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: const TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    subtitle,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontSize: 12.5,
                      color: scheme.onSurfaceVariant,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 8),
            Icon(
              Icons.chevron_right_rounded,
              color: scheme.onSurfaceVariant,
            ),
          ],
        ),
      ),
    );
  }
}

class AppearanceSettingsScreen extends StatelessWidget {
  final VaultController controller;

  const AppearanceSettingsScreen({super.key, required this.controller});

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: controller,
      builder: (context, _) {
        final ctrl = controller;
        final prefs = ctrl.prefs;
        final scheme = Theme.of(context).colorScheme;
        final clampedScale = prefs.textScaleFactor.clamp(0.85, 1.20).toDouble();

        return Scaffold(
          appBar: AppBar(title: const Text('外观与液态玻璃')),
          body: ListView(
            padding: const EdgeInsets.fromLTRB(16, 10, 16, 32),
            children: [
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const _SectionLabel('主题预设'),
                      const SizedBox(height: 10),
                      LayoutBuilder(
                        builder: (context, constraints) {
                          const spacing = 10.0;
                          final cols = constraints.maxWidth >= 520 ? 3 : 2;
                          final tileW =
                              (constraints.maxWidth - spacing * (cols - 1)) /
                                  cols;
                          return Wrap(
                            spacing: spacing,
                            runSpacing: spacing,
                            children: [
                              SizedBox(
                                width: tileW,
                                child: _ThemePresetOptionCard(
                                  title: '简约默认',
                                  subtitle: '克制纯净白',
                                  primaryColor: const Color(0xFF2563EB),
                                  secondaryColor: const Color(0xFFE6ECF4),
                                  selected: prefs.themePreset ==
                                      ThemePresetPreference.minimalDefault,
                                  onTap: () => ctrl.updatePreferences(
                                    prefs.copyWith(
                                      themePreset:
                                          ThemePresetPreference.minimalDefault,
                                      primaryColorValue: 0xFF2563EB,
                                      colorStyle: ColorStylePreference.vivid,
                                    ),
                                  ),
                                ),
                              ),
                              SizedBox(
                                width: tileW,
                                child: _ThemePresetOptionCard(
                                  title: '云朵苏打',
                                  subtitle: '玉桂狗风 · 奶蓝',
                                  primaryColor: PrismColors.cloudSodaSky,
                                  secondaryColor: PrismColors.cloudSodaPink,
                                  preset: ThemePresetPreference.cinnamoroll,
                                  selected: prefs.themePreset ==
                                      ThemePresetPreference.cinnamoroll,
                                  onTap: () => ctrl.updatePreferences(
                                    prefs.copyWith(
                                      themePreset:
                                          ThemePresetPreference.cinnamoroll,
                                      primaryColorValue: 0xFF5AAFE8,
                                      theme: AppThemePreference.light,
                                      pureBlack: false,
                                      colorStyle: ColorStylePreference.soft,
                                    ),
                                  ),
                                ),
                              ),
                              SizedBox(
                                width: tileW,
                                child: _ThemePresetOptionCard(
                                  title: '草莓舒芙蕾',
                                  subtitle: '美乐蒂风 · 樱粉',
                                  primaryColor: PrismColors.strawberryPink,
                                  secondaryColor: PrismColors.strawberryCream,
                                  preset:
                                      ThemePresetPreference.strawberrySouffle,
                                  selected: prefs.themePreset ==
                                      ThemePresetPreference.strawberrySouffle,
                                  onTap: () => ctrl.updatePreferences(
                                    prefs.copyWith(
                                      themePreset: ThemePresetPreference
                                          .strawberrySouffle,
                                      primaryColorValue: 0xFFFF7CA3,
                                      theme: AppThemePreference.light,
                                      pureBlack: false,
                                      colorStyle: ColorStylePreference.soft,
                                    ),
                                  ),
                                ),
                              ),
                              SizedBox(
                                width: tileW,
                                child: _ThemePresetOptionCard(
                                  title: '甜酷黑莓',
                                  subtitle: '库洛米风 · 丁香',
                                  primaryColor: PrismColors.kuromiPurple,
                                  secondaryColor: PrismColors.kuromiPink,
                                  preset:
                                      ThemePresetPreference.blackberryKuromi,
                                  selected: prefs.themePreset ==
                                      ThemePresetPreference.blackberryKuromi,
                                  onTap: () => ctrl.updatePreferences(
                                    prefs.copyWith(
                                      themePreset: ThemePresetPreference
                                          .blackberryKuromi,
                                      primaryColorValue: 0xFF9D7BFF,
                                      theme: AppThemePreference.light,
                                      pureBlack: false,
                                      colorStyle: ColorStylePreference.soft,
                                    ),
                                  ),
                                ),
                              ),
                              SizedBox(
                                width: tileW,
                                child: _ThemePresetOptionCard(
                                  title: '焦糖布丁',
                                  subtitle: '布丁狗风 · 奶黄',
                                  primaryColor: PrismColors.puddingGold,
                                  secondaryColor: PrismColors.puddingCaramel,
                                  preset: ThemePresetPreference.caramelPudding,
                                  selected: prefs.themePreset ==
                                      ThemePresetPreference.caramelPudding,
                                  onTap: () => ctrl.updatePreferences(
                                    prefs.copyWith(
                                      themePreset:
                                          ThemePresetPreference.caramelPudding,
                                      primaryColorValue: 0xFFE5A93B,
                                      theme: AppThemePreference.light,
                                      pureBlack: false,
                                      colorStyle: ColorStylePreference.soft,
                                    ),
                                  ),
                                ),
                              ),
                            ],
                          );
                        },
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 14),
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const _SectionLabel('主题风格'),
                      const SizedBox(height: 6),
                      pui.SegmentedControl<AppThemePreference>(
                        segments: const [
                          (AppThemePreference.light, '简约白'),
                          (AppThemePreference.dark, '暗夜模式'),
                          (AppThemePreference.system, '跟随系统'),
                        ],
                        value: prefs.theme,
                        onChanged: (v) => ctrl.updatePreferences(
                          prefs.copyWith(theme: v),
                        ),
                      ),
                      const SizedBox(height: 8),
                      _PrismSwitchRow(
                        title: '纯黑暗夜模式 (AMOLED)',
                        subtitle: '暗夜模式下使用纯黑背景与更深层级对比',
                        value: prefs.pureBlack,
                        onChanged: (v) => ctrl.updatePreferences(
                          prefs.copyWith(pureBlack: v),
                        ),
                      ),
                      const SizedBox(height: 10),
                      const _SectionLabel('主题强调色'),
                      const SizedBox(height: 8),
                      Wrap(
                        spacing: 10,
                        runSpacing: 10,
                        children: PrismTheme.presetSeedColors.map((preset) {
                          final selected =
                              prefs.primaryColorValue == preset.value;
                          final color = Color(preset.value);
                          return Tooltip(
                            message: preset.label,
                            child: InkWell(
                              customBorder: const CircleBorder(),
                              onTap: () => ctrl.updatePreferences(
                                prefs.copyWith(primaryColorValue: preset.value),
                              ),
                              child: Container(
                                width: 34,
                                height: 34,
                                decoration: BoxDecoration(
                                  color: color,
                                  shape: BoxShape.circle,
                                  border: Border.all(
                                    color: selected
                                        ? scheme.onSurface
                                        : scheme.outline.withValues(alpha: 0.6),
                                    width: selected ? 2.4 : 1,
                                  ),
                                  boxShadow: selected
                                      ? [
                                          BoxShadow(
                                            color: color.withValues(alpha: 0.36),
                                            blurRadius: 8,
                                          ),
                                        ]
                                      : null,
                                ),
                                child: selected
                                    ? const Icon(
                                        Icons.check_rounded,
                                        color: Colors.white,
                                        size: 18,
                                      )
                                    : null,
                              ),
                            ),
                          );
                        }).toList(),
                      ),
                      const SizedBox(height: 14),
                      const _SectionLabel('配色风格'),
                      const SizedBox(height: 6),
                      pui.SegmentedControl<ColorStylePreference>(
                        segments: const [
                          (ColorStylePreference.vivid, '鲜明'),
                          (ColorStylePreference.tinted, '微醺'),
                          (ColorStylePreference.soft, '柔和'),
                          (ColorStylePreference.monochrome, '极简灰'),
                        ],
                        value: prefs.colorStyle,
                        onChanged: (v) => ctrl.updatePreferences(
                          prefs.copyWith(colorStyle: v),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 14),
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const _SectionLabel('液态玻璃质感'),
                      const SizedBox(height: 6),
                      pui.SegmentedControl<LiquidGlassPreference>(
                        segments: const [
                          (LiquidGlassPreference.off, '关闭'),
                          (LiquidGlassPreference.standard, '标准'),
                          (LiquidGlassPreference.ultra, '极致'),
                        ],
                        value: prefs.liquidGlass,
                        onChanged: (v) => ctrl.updatePreferences(
                          prefs.copyWith(liquidGlass: v),
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        '参考 FlClash 同款实时折射玻璃，低配设备可切至标准或关闭',
                        style: TextStyle(
                          fontSize: 11.5,
                          color: scheme.onSurfaceVariant,
                        ),
                      ),
                      const SizedBox(height: 14),
                      const _SectionLabel('底部导航栏样式'),
                      const SizedBox(height: 6),
                      pui.SegmentedControl<bool>(
                        segments: const [
                          (true, '悬浮玻璃底栏'),
                          (false, '经典停靠底栏'),
                        ],
                        value: prefs.floatingNavigationBar,
                        onChanged: (v) => ctrl.updatePreferences(
                          prefs.copyWith(floatingNavigationBar: v),
                        ),
                      ),
                      const SizedBox(height: 14),
                      const _SectionLabel('标签切换动效'),
                      const SizedBox(height: 6),
                      pui.SegmentedControl<TabTransitionPreference>(
                        segments: const [
                          (TabTransitionPreference.fade, '柔和淡入'),
                          (TabTransitionPreference.slide, '平滑动效'),
                          (TabTransitionPreference.none, '无动画'),
                        ],
                        value: prefs.tabAnimation,
                        onChanged: (v) => ctrl.updatePreferences(
                          prefs.copyWith(tabAnimation: v),
                        ),
                      ),
                      const SizedBox(height: 12),
                      Row(
                        children: [
                          const Expanded(child: _SectionLabel('界面字号缩放')),
                          Text(
                            '${(clampedScale * 100).round()}%',
                            style: TextStyle(
                              fontSize: 12.5,
                              fontWeight: FontWeight.w700,
                              color: scheme.primary,
                            ),
                          ),
                          if ((clampedScale - 1.0).abs() > 0.01) ...[
                            const SizedBox(width: 6),
                            TextButton(
                              style: TextButton.styleFrom(
                                visualDensity: VisualDensity.compact,
                                padding:
                                    const EdgeInsets.symmetric(horizontal: 8),
                              ),
                              onPressed: () => ctrl.updatePreferences(
                                prefs.copyWith(textScaleFactor: 1.0),
                              ),
                              child: const Text('重置'),
                            ),
                          ],
                        ],
                      ),
                      Slider(
                        min: 0.85,
                        max: 1.20,
                        divisions: 7,
                        value: clampedScale,
                        label: '${(clampedScale * 100).round()}%',
                        onChanged: (v) => ctrl.updatePreferences(
                          prefs.copyWith(textScaleFactor: v),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}

class SecuritySettingsScreen extends StatefulWidget {
  final VaultController controller;

  const SecuritySettingsScreen({super.key, required this.controller});

  @override
  State<SecuritySettingsScreen> createState() => _SecuritySettingsScreenState();
}

class _SecuritySettingsScreenState extends State<SecuritySettingsScreen> {
  Future<void> _changeMasterPasswordDialog() async {
    final oldCtrl = TextEditingController();
    final newCtrl = TextEditingController();
    final confirmCtrl = TextEditingController();
    String? err;

    await showDialog<void>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setDialog) => AlertDialog(
          title: const Text('更改主密码'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(
                controller: oldCtrl,
                obscureText: true,
                decoration: const InputDecoration(labelText: '当前主密码'),
              ),
              const SizedBox(height: 10),
              TextField(
                controller: newCtrl,
                obscureText: true,
                decoration: const InputDecoration(labelText: '新主密码（至少 6 位）'),
              ),
              const SizedBox(height: 10),
              TextField(
                controller: confirmCtrl,
                obscureText: true,
                decoration: const InputDecoration(labelText: '确认新主密码'),
              ),
              if (err != null) ...[
                const SizedBox(height: 10),
                Text(
                  err!,
                  style: TextStyle(color: Theme.of(ctx).colorScheme.error),
                ),
              ],
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(ctx).pop(),
              child: const Text('取消'),
            ),
            FilledButton(
              onPressed: () async {
                if (newCtrl.text.length < 6) {
                  setDialog(() => err = '新主密码至少需要 6 位');
                  return;
                }
                if (newCtrl.text != confirmCtrl.text) {
                  setDialog(() => err = '两次新密码不一致');
                  return;
                }
                try {
                  await widget.controller.changeMasterPassword(
                    oldCtrl.text,
                    newCtrl.text,
                  );
                  if (ctx.mounted) Navigator.of(ctx).pop();
                  if (mounted) {
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(content: Text('主密码已更新并重新加密保险库')),
                    );
                  }
                } on VaultDecryptionException catch (e) {
                  setDialog(() => err = e.message);
                }
              },
              child: const Text('确认修改'),
            ),
          ],
        ),
      ),
    );
    oldCtrl.dispose();
    newCtrl.dispose();
    confirmCtrl.dispose();
  }

  Future<void> _confirmWipeVault() async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('清空本地保险库？'),
        content: const Text(
          '这将永久删除本设备上的本地加密保险库。请确保你已导出 .prism 离线备份！',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: const Text('取消'),
          ),
          FilledButton(
            style: FilledButton.styleFrom(
              backgroundColor: Theme.of(ctx).colorScheme.error,
            ),
            onPressed: () => Navigator.of(ctx).pop(true),
            child: const Text('确认清空'),
          ),
        ],
      ),
    );
    if (confirmed == true) {
      await widget.controller.wipeLocalVault();
      if (mounted) {
        Navigator.of(context).popUntil((route) => route.isFirst);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: widget.controller,
      builder: (context, _) {
        final ctrl = widget.controller;
        final prefs = ctrl.prefs;
        final scheme = Theme.of(context).colorScheme;

        return Scaffold(
          appBar: AppBar(title: const Text('安全与隐私策略')),
          body: ListView(
            padding: const EdgeInsets.fromLTRB(16, 10, 16, 32),
            children: [
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      DropdownButtonFormField<int>(
                        initialValue: prefs.autoLockMinutes,
                        decoration: const InputDecoration(labelText: '切后台自动锁定'),
                        items: const [
                          DropdownMenuItem(value: 1, child: Text('1 分钟后自动锁定')),
                          DropdownMenuItem(value: 5, child: Text('5 分钟后自动锁定')),
                          DropdownMenuItem(value: 15, child: Text('15 分钟后自动锁定')),
                          DropdownMenuItem(value: 0, child: Text('不自动锁定')),
                        ],
                        onChanged: (v) {
                          if (v != null) {
                            ctrl.updatePreferences(
                              prefs.copyWith(autoLockMinutes: v),
                            );
                          }
                        },
                      ),
                      const SizedBox(height: 8),
                      _PrismSwitchRow(
                        title: '系统生物识别解锁（指纹 / 面容）',
                        subtitle: ctrl.biometricAvailable
                            ? (ctrl.biometricEnabled
                                ? '已绑定系统硬件密钥库，可快速解密进入'
                                : '点击开启以绑定本机指纹或面容')
                            : '当前设备暂不支持或未录入系统生物识别',
                        value: ctrl.biometricEnabled,
                        onChanged: !ctrl.biometricAvailable
                            ? null
                            : (v) async {
                                if (v) {
                                  final res =
                                      await ctrl.enableBiometricUnlock();
                                  if (!context.mounted) return;
                                  ScaffoldMessenger.of(context).showSnackBar(
                                    SnackBar(
                                      content: Text(
                                        res.ok
                                            ? '已开启系统生物识别解锁'
                                            : (res.message.isNotEmpty
                                                ? res.message
                                                : '未能开启生物识别'),
                                      ),
                                    ),
                                  );
                                } else {
                                  await ctrl.disableBiometricUnlock();
                                  if (!context.mounted) return;
                                  ScaffoldMessenger.of(context).showSnackBar(
                                    const SnackBar(
                                        content: Text('已关闭系统生物识别解锁')),
                                  );
                                }
                              },
                      ),
                      if (ctrl.biometricEnabled)
                        _PrismSwitchRow(
                          title: '打开锁定页时自动唤起生物识别',
                          value: prefs.biometricAutoPrompt,
                          onChanged: (v) => ctrl.updatePreferences(
                            prefs.copyWith(biometricAutoPrompt: v),
                          ),
                        ),
                      _PrismSwitchRow(
                        title: '禁止系统截屏 (FLAG_SECURE)',
                        subtitle:
                            '开启后可阻止系统截屏，但后台预览将显示空白；关闭时切后台仍会由隐私护盾遮挡内容',
                        value: prefs.preventScreenshots,
                        onChanged: (v) => ctrl.updatePreferences(
                          prefs.copyWith(preventScreenshots: v),
                        ),
                      ),
                      _PrismSwitchRow(
                        title: '默认开启敏感字段隐私遮罩',
                        value: prefs.defaultPrivacyMask,
                        onChanged: (v) => ctrl.updatePreferences(
                          prefs.copyWith(defaultPrivacyMask: v),
                        ),
                      ),
                      _PrismSwitchRow(
                        title: '复制敏感字段 30 秒后自动清空剪贴板',
                        value: prefs.autoClearClipboard,
                        onChanged: (v) => ctrl.updatePreferences(
                          prefs.copyWith(autoClearClipboard: v),
                        ),
                      ),
                      _PrismSwitchRow(
                        title: '本地到期与保号通知提醒',
                        subtitle: '解锁时自动检查 30 天内到期的 SIM 卡、银行卡与开发密钥并发送本地通知',
                        value: prefs.expiryNotificationsEnabled,
                        onChanged: (v) async {
                          if (v) {
                            await ExpiryNotificationService.instance
                                .requestPermission();
                          }
                          await ctrl.updatePreferences(
                            prefs.copyWith(expiryNotificationsEnabled: v),
                          );
                          if (v) {
                            await ctrl.checkAndNotifyExpiring();
                          }
                        },
                      ),
                      const Divider(height: 16),
                      ListTile(
                        contentPadding: EdgeInsets.zero,
                        leading: const Icon(Icons.password_rounded),
                        title: const Text('Android 系统自动填充服务'),
                        subtitle: const Text('在系统设置中将「棱镜」设为自动填充提供方，仅在保险库解锁期间提供匹配'),
                        trailing: const Icon(Icons.open_in_new_rounded, size: 18),
                        onTap: () => AutofillBridgeService.instance
                            .openAutofillSettings(),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 14),
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const _SectionLabel('保险库密钥与高危操作'),
                      const SizedBox(height: 12),
                      Wrap(
                        spacing: 10,
                        runSpacing: 8,
                        children: [
                          FilledButton.tonalIcon(
                            onPressed: _changeMasterPasswordDialog,
                            icon: const Icon(Icons.password_rounded, size: 18),
                            label: const Text('更改主密码'),
                          ),
                          OutlinedButton.icon(
                            style: OutlinedButton.styleFrom(
                              foregroundColor: scheme.error,
                            ),
                            onPressed: _confirmWipeVault,
                            icon: const Icon(Icons.delete_forever_outlined,
                                size: 18),
                            label: const Text('清空本地保险库'),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}

class BackupSettingsScreen extends StatefulWidget {
  final VaultController controller;

  const BackupSettingsScreen({super.key, required this.controller});

  @override
  State<BackupSettingsScreen> createState() => _BackupSettingsScreenState();
}

class _BackupSettingsScreenState extends State<BackupSettingsScreen> {
  Future<void> _exportFullZip() async {
    final zipBytes = await widget.controller.exportBackupZip(
      includeVault: true,
      includeAttachments: true,
    );
    final stamp = DateFormat('yyyyMMdd_HHmm').format(DateTime.now());
    final savedUri = await FilePicker.saveFile(
      dialogTitle: '导出完整加密备份 (.zip)',
      fileName: 'prism_full_backup_$stamp.zip',
      bytes: zipBytes,
    );
    if (!mounted) return;
    if (savedUri != null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('已导出加密 ZIP 完整备份（资产库 + 加密图片）')),
      );
    }
  }

  Future<void> _exportVaultOnlyFile() async {
    final payload = await widget.controller.exportEncryptedPayload();
    final stamp = DateFormat('yyyyMMdd_HHmm').format(DateTime.now());
    final bytes = Uint8List.fromList(utf8.encode(payload));
    final savedUri = await FilePicker.saveFile(
      dialogTitle: '仅导出资产数据 (.prism)',
      fileName: 'prism_vault_$stamp.prism',
      bytes: bytes,
    );
    if (!mounted) return;
    if (savedUri != null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('已导出轻量级 .prism 资产备份文件')),
      );
    }
  }

  Future<void> _exportAttachmentsOnlyZip() async {
    final count = await widget.controller.storedAttachmentCount;
    if (count == 0) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('当前没有可导出的加密图片附件')),
      );
      return;
    }
    final zipBytes = await widget.controller.exportBackupZip(
      includeVault: false,
      includeAttachments: true,
    );
    final stamp = DateFormat('yyyyMMdd_HHmm').format(DateTime.now());
    final savedUri = await FilePicker.saveFile(
      dialogTitle: '仅导出加密图片包 (.zip)',
      fileName: 'prism_images_$stamp.zip',
      bytes: zipBytes,
    );
    if (!mounted) return;
    if (savedUri != null) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('已单独导出 $count 张加密图片 (.zip)')),
      );
    }
  }

  Future<void> _copyBackupPayload() async {
    final payload = await widget.controller.exportEncryptedPayload();
    if (!mounted) return;
    await ClipboardHelper.copyText(
      context,
      label: '加密备份文本',
      value: payload,
      isSensitive: false,
      autoClear: false,
    );
  }

  Future<void> _importBackupFile() async {
    final picked = await FilePicker.pickFile(
      dialogTitle: '选择棱镜备份 (.zip / .prism)',
      type: FileType.any,
    );
    if (picked == null || !mounted) return;
    final bytes = await picked.readAsBytes();
    final isZip = picked.name.toLowerCase().endsWith('.zip') ||
        (bytes.length >= 2 && bytes[0] == 0x50 && bytes[1] == 0x4B);
    if (!mounted) return;
    if (isZip) {
      await _runZipImportDialog(bytes);
    } else {
      final content = utf8.decode(bytes);
      await _runImportDialog(content);
    }
  }

  Future<void> _importPastedBackup() async {
    final textCtrl = TextEditingController();
    final raw = await showDialog<String>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('粘贴加密备份文本'),
        content: TextField(
          controller: textCtrl,
          maxLines: 6,
          decoration: const InputDecoration(hintText: '粘贴 .prism JSON 内容...'),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(),
            child: const Text('取消'),
          ),
          FilledButton(
            onPressed: () => Navigator.of(ctx).pop(textCtrl.text.trim()),
            child: const Text('下一步'),
          ),
        ],
      ),
    );
    textCtrl.dispose();
    if (raw == null || raw.isEmpty || !mounted) return;
    await _runImportDialog(raw);
  }

  Future<void> _runZipImportDialog(Uint8List zipBytes) async {
    final pwdCtrl = TextEditingController();
    var merge = true;
    var importVault = true;
    var importAttachments = true;

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setDialog) => AlertDialog(
          title: const Text('解密并导入 ZIP 备份'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(
                controller: pwdCtrl,
                obscureText: true,
                autofocus: true,
                decoration: const InputDecoration(labelText: '备份主密码'),
              ),
              const SizedBox(height: 10),
              CheckboxListTile(
                contentPadding: EdgeInsets.zero,
                title: const Text('导入资产数据'),
                value: importVault,
                onChanged: (v) =>
                    setDialog(() => importVault = v ?? true),
              ),
              CheckboxListTile(
                contentPadding: EdgeInsets.zero,
                title: const Text('导入加密图片附件'),
                value: importAttachments,
                onChanged: (v) =>
                    setDialog(() => importAttachments = v ?? true),
              ),
              if (importVault)
                SwitchListTile(
                  contentPadding: EdgeInsets.zero,
                  title: const Text('与当前保险库智能合并'),
                  subtitle: const Text('关闭则使用备份内容覆盖当前保险库'),
                  value: merge,
                  onChanged: (v) => setDialog(() => merge = v),
                ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(ctx).pop(false),
              child: const Text('取消'),
            ),
            FilledButton(
              onPressed: () => Navigator.of(ctx).pop(true),
              child: const Text('开始导入'),
            ),
          ],
        ),
      ),
    );

    final pwd = pwdCtrl.text;
    pwdCtrl.dispose();
    if (confirmed != true || pwd.isEmpty || !mounted) return;

    try {
      final msg = await widget.controller.importBackupZip(
        zipBytes,
        pwd,
        mergeWithCurrent: merge,
        importVault: importVault,
        importAttachments: importAttachments,
      );
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(msg)));
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('导入失败：$e')),
      );
    }
  }

  Future<void> _runImportDialog(String payload) async {
    final pwdCtrl = TextEditingController();
    var merge = true;

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setDialog) => AlertDialog(
          title: const Text('解密并导入备份'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(
                controller: pwdCtrl,
                obscureText: true,
                autofocus: true,
                decoration: const InputDecoration(labelText: '备份文件主密码'),
              ),
              const SizedBox(height: 12),
              SwitchListTile(
                contentPadding: EdgeInsets.zero,
                title: const Text('与当前保险库智能合并'),
                subtitle: const Text('关闭则使用备份内容覆盖当前保险库'),
                value: merge,
                onChanged: (v) => setDialog(() => merge = v),
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(ctx).pop(false),
              child: const Text('取消'),
            ),
            FilledButton(
              onPressed: () => Navigator.of(ctx).pop(true),
              child: const Text('开始导入'),
            ),
          ],
        ),
      ),
    );

    final pwd = pwdCtrl.text;
    pwdCtrl.dispose();
    if (confirmed != true || pwd.isEmpty || !mounted) return;

    try {
      final msg = await widget.controller.importEncryptedPayload(
        payload,
        pwd,
        mergeWithCurrent: merge,
      );
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(msg)));
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('导入失败：$e')),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Scaffold(
      appBar: AppBar(title: const Text('离线加密备份与恢复')),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 10, 16, 32),
        children: [
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    '打包 / 分包导出',
                    style: TextStyle(fontSize: 15, fontWeight: FontWeight.w700),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    '图片附件与资产数据采用独立的 PBKDF2 + AES-256-GCM 加密。可一键打包为 ZIP，也可在图片较大时分开导出或导入。',
                    style: TextStyle(
                      fontSize: 13,
                      height: 1.5,
                      color: scheme.onSurfaceVariant,
                    ),
                  ),
                  const SizedBox(height: 14),
                  Wrap(
                    spacing: 10,
                    runSpacing: 8,
                    children: [
                      FilledButton.icon(
                        onPressed: _exportFullZip,
                        icon: const Icon(Icons.folder_zip_outlined, size: 18),
                        label: const Text('完整加密打包 (.zip)'),
                      ),
                      FilledButton.tonalIcon(
                        onPressed: _exportVaultOnlyFile,
                        icon:
                            const Icon(Icons.file_download_outlined, size: 18),
                        label: const Text('仅导出资产 (.prism)'),
                      ),
                      OutlinedButton.icon(
                        onPressed: _exportAttachmentsOnlyZip,
                        icon: const Icon(Icons.photo_library_outlined,
                            size: 18),
                        label: const Text('仅导出加密图片 (.zip)'),
                      ),
                      OutlinedButton.icon(
                        onPressed: _copyBackupPayload,
                        icon: const Icon(Icons.copy_all_rounded, size: 18),
                        label: const Text('复制资产密文'),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 14),
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    '导入恢复',
                    style: TextStyle(fontSize: 15, fontWeight: FontWeight.w700),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    '支持导入完整 .zip、纯图片 .zip 或纯资产 .prism 文件，可按需勾选仅恢复资产或仅导入图片。',
                    style: TextStyle(
                      fontSize: 13,
                      height: 1.5,
                      color: scheme.onSurfaceVariant,
                    ),
                  ),
                  const SizedBox(height: 14),
                  Wrap(
                    spacing: 10,
                    runSpacing: 8,
                    children: [
                      FilledButton.tonalIcon(
                        onPressed: _importBackupFile,
                        icon: const Icon(Icons.file_upload_outlined, size: 18),
                        label: const Text('选择文件导入 (.zip / .prism)'),
                      ),
                      OutlinedButton.icon(
                        onPressed: _importPastedBackup,
                        icon: const Icon(Icons.paste_rounded, size: 18),
                        label: const Text('粘贴文本恢复'),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _SectionLabel extends StatelessWidget {
  final String text;

  const _SectionLabel(this.text);

  @override
  Widget build(BuildContext context) {
    return Text(
      text,
      style: TextStyle(
        fontSize: 12.5,
        fontWeight: FontWeight.w600,
        color: Theme.of(context).colorScheme.onSurfaceVariant,
      ),
    );
  }
}

class _PrismSwitchRow extends StatelessWidget {
  final String title;
  final String? subtitle;
  final bool value;
  final ValueChanged<bool>? onChanged;

  const _PrismSwitchRow({
    required this.title,
    this.subtitle,
    required this.value,
    required this.onChanged,
  });

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final enabled = onChanged != null;
    return InkWell(
      borderRadius: BorderRadius.circular(12),
      onTap: enabled ? () => onChanged!(!value) : null,
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 8),
        child: Row(
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: TextStyle(
                      fontSize: 14.5,
                      fontWeight: FontWeight.w500,
                      color: enabled
                          ? scheme.onSurface
                          : scheme.onSurface.withValues(alpha: 0.45),
                    ),
                  ),
                  if (subtitle != null && subtitle!.isNotEmpty) ...[
                    const SizedBox(height: 2),
                    Text(
                      subtitle!,
                      style: TextStyle(
                        fontSize: 12,
                        color: scheme.onSurfaceVariant,
                      ),
                    ),
                  ],
                ],
              ),
            ),
            const SizedBox(width: 12),
            pui.Switch(value: value, onChanged: onChanged),
          ],
        ),
      ),
    );
  }
}

class _ThemePresetOptionCard extends StatelessWidget {
  final String title;
  final String subtitle;
  final Color primaryColor;
  final Color secondaryColor;
  final ThemePresetPreference? preset;
  final bool selected;
  final VoidCallback onTap;

  const _ThemePresetOptionCard({
    required this.title,
    required this.subtitle,
    required this.primaryColor,
    required this.secondaryColor,
    this.preset,
    required this.selected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Material(
      color: selected
          ? primaryColor.withValues(alpha: 0.12)
          : scheme.surfaceContainerLow,
      shape: RoundedSuperellipseBorder(
        borderRadius: BorderRadius.circular(16),
        side: BorderSide(
          color: selected ? primaryColor : scheme.outline,
          width: selected ? 1.6 : 1,
        ),
      ),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
          child: Row(
            children: [
              if (preset != null && preset!.isCartoon)
                CartoonMascotBadge(preset: preset!, size: 30)
              else
                SizedBox(
                  width: 28,
                  height: 22,
                  child: Stack(
                    children: [
                      Positioned(
                        left: 0,
                        top: 2,
                        child: Container(
                          width: 18,
                          height: 18,
                          decoration: BoxDecoration(
                            color: primaryColor,
                            shape: BoxShape.circle,
                          ),
                        ),
                      ),
                      Positioned(
                        right: 0,
                        top: 2,
                        child: Container(
                        width: 16,
                        height: 16,
                        decoration: BoxDecoration(
                          color: secondaryColor,
                          shape: BoxShape.circle,
                          border: Border.all(
                            color: Colors.white,
                            width: 1.5,
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: 13.5,
                        fontWeight: FontWeight.w700,
                        color: selected ? primaryColor : scheme.onSurface,
                      ),
                    ),
                    const SizedBox(height: 1),
                    Text(
                      subtitle,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: 11,
                        color: scheme.onSurfaceVariant,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

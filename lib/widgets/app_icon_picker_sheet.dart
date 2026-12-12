import 'dart:convert';
import 'dart:typed_data';

import 'package:material_ui/material_ui.dart';
import 'package:prism_ui/prism_ui.dart' as pui;

import '../core/constants/preset_icons.dart';
import '../core/services/installed_apps_service.dart';
import '../core/storage/vault_storage.dart';
import 'cartoon_theme_decor.dart';

enum _PickerTab { installedApps, presetSymbols }

class AppIconPickResult {
  final String? iconBase64;
  final String? packageName;
  final String? appName;
  final String? presetIconKey;
  final int? presetColorValue;
  final bool cleared;

  const AppIconPickResult({
    this.iconBase64,
    this.packageName,
    this.appName,
    this.presetIconKey,
    this.presetColorValue,
    this.cleared = false,
  });
}

Future<AppIconPickResult?> showAppIconPickerSheet(
  BuildContext context, {
  InstalledAppsService? service,
  bool hasCustomIcon = false,
  Color? accentColor,
  int? initialPresetColorValue,
}) {
  return showModalBottomSheet<AppIconPickResult>(
    context: context,
    isScrollControlled: true,
    showDragHandle: true,
    builder: (ctx) => _AppIconPickerSheet(
      service: service ?? InstalledAppsService.instance,
      hasCustomIcon: hasCustomIcon,
      accentColor: accentColor,
      initialPresetColorValue: initialPresetColorValue,
    ),
  );
}

class _AppIconPickerSheet extends StatefulWidget {
  final InstalledAppsService service;
  final bool hasCustomIcon;
  final Color? accentColor;
  final int? initialPresetColorValue;

  const _AppIconPickerSheet({
    required this.service,
    required this.hasCustomIcon,
    this.accentColor,
    this.initialPresetColorValue,
  });

  @override
  State<_AppIconPickerSheet> createState() => _AppIconPickerSheetState();
}

class _AppIconPickerSheetState extends State<_AppIconPickerSheet> {
  static const List<int?> _presetColorChoices = <int?>[
    null, // 默认分类色
    0xFF2563EB,
    0xFF5AAFE8,
    0xFFFF7CA3,
    0xFF9D7BFF,
    0xFFE5A93B,
    0xFF0891B2,
    0xFF059669,
    0xFFE11D48,
    0xFF475569,
  ];

  final _searchCtrl = TextEditingController();
  late _PickerTab _tab;
  late Future<List<InstalledAppInfo>> _appsFuture;
  int? _selectedPresetColorValue;
  bool _picking = false;

  @override
  void initState() {
    super.initState();
    _selectedPresetColorValue = widget.initialPresetColorValue;
    _tab = widget.service.isSupported
        ? _PickerTab.installedApps
        : _PickerTab.presetSymbols;
    _appsFuture = widget.service.listInstalledApps();
  }

  @override
  void dispose() {
    _searchCtrl.dispose();
    super.dispose();
  }

  Future<void> _selectApp(InstalledAppInfo app) async {
    if (_picking) return;
    setState(() => _picking = true);
    try {
      final bytes = await widget.service.getAppIconBytes(app.packageName);
      if (!mounted) return;
      if (bytes == null || bytes.isEmpty) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('未能读取「${app.appName}」的应用图标')),
        );
        return;
      }
      Navigator.of(context).pop(
        AppIconPickResult(
          iconBase64: base64Encode(bytes),
          packageName: app.packageName,
          appName: app.appName,
        ),
      );
    } finally {
      if (mounted) setState(() => _picking = false);
    }
  }

  void _selectPreset(PresetIconOption option) {
    Navigator.of(context).pop(
      AppIconPickResult(
        presetIconKey: option.key,
        appName: option.label,
        presetColorValue: _selectedPresetColorValue,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final maxH = MediaQuery.sizeOf(context).height * 0.78;
    final accent = widget.accentColor ?? scheme.primary;

    return SizedBox(
      height: maxH,
      child: Padding(
        padding: EdgeInsets.fromLTRB(
          20,
          0,
          20,
          16 + MediaQuery.of(context).viewInsets.bottom,
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(
                    '选择图标',
                    style: Theme.of(context).textTheme.titleLarge?.copyWith(
                          fontWeight: FontWeight.w700,
                        ),
                  ),
                ),
                if (widget.hasCustomIcon)
                  IconButton(
                    tooltip: '恢复默认图标',
                    onPressed: () => Navigator.of(context).pop(
                      const AppIconPickResult(cleared: true),
                    ),
                    icon: const Icon(Icons.restart_alt_rounded),
                  ),
              ],
            ),
            const SizedBox(height: 10),
            SizedBox(
              width: double.infinity,
              child: pui.SegmentedControl<_PickerTab>(
                segments: const [
                  (_PickerTab.installedApps, '本机应用'),
                  (_PickerTab.presetSymbols, '简约图标'),
                ],
                value: _tab,
                onChanged: (tab) => setState(() => _tab = tab),
              ),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: _searchCtrl,
              onChanged: (_) => setState(() {}),
              decoration: InputDecoration(
                hintText: _tab == _PickerTab.installedApps
                    ? '搜索应用名称或包名...'
                    : '搜索图标（如：邮箱、银行、服务器）...',
                prefixIcon: const Icon(Icons.search_rounded),
                suffixIcon: _searchCtrl.text.isNotEmpty
                    ? IconButton(
                        onPressed: () {
                          _searchCtrl.clear();
                          setState(() {});
                        },
                        icon: const Icon(Icons.close_rounded),
                      )
                    : null,
              ),
            ),
            const SizedBox(height: 14),
            Expanded(
              child: _tab == _PickerTab.presetSymbols
                  ? _buildPresetGrid(accent, scheme)
                  : _buildInstalledAppsGrid(scheme),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildPresetGrid(Color accent, ColorScheme scheme) {
    final effectiveAccent = _selectedPresetColorValue != null
        ? Color(_selectedPresetColorValue!)
        : accent;
    final q = _searchCtrl.text.trim().toLowerCase();
    final filtered = q.isEmpty
        ? PresetIcons.all
        : PresetIcons.all
            .where((e) =>
                e.label.toLowerCase().contains(q) ||
                e.key.toLowerCase().contains(q))
            .toList();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SizedBox(
          height: 36,
          child: ListView.separated(
            scrollDirection: Axis.horizontal,
            itemCount: _presetColorChoices.length,
            separatorBuilder: (_, _) => const SizedBox(width: 8),
            itemBuilder: (_, index) {
              final value = _presetColorChoices[index];
              final selected = _selectedPresetColorValue == value;
              final swatchColor = value != null ? Color(value) : accent;
              return InkWell(
                onTap: () => setState(() => _selectedPresetColorValue = value),
                borderRadius: BorderRadius.circular(18),
                child: Tooltip(
                  message: value == null ? '默认分类色' : '自定义色彩',
                  child: AnimatedContainer(
                    duration: const Duration(milliseconds: 160),
                    width: 32,
                    height: 32,
                    decoration: BoxDecoration(
                      color: swatchColor.withValues(alpha: selected ? 0.22 : 0.12),
                      shape: BoxShape.circle,
                      border: Border.all(
                        color: selected
                            ? swatchColor
                            : swatchColor.withValues(alpha: 0.35),
                        width: selected ? 2 : 1,
                      ),
                    ),
                    child: Center(
                      child: Container(
                        width: 16,
                        height: 16,
                        decoration: BoxDecoration(
                          color: swatchColor,
                          shape: BoxShape.circle,
                        ),
                        child: selected
                            ? const Icon(
                                Icons.check_rounded,
                                size: 11,
                                color: Colors.white,
                              )
                            : null,
                      ),
                    ),
                  ),
                ),
              );
            },
          ),
        ),
        const SizedBox(height: 10),
        Expanded(
          child: filtered.isEmpty
              ? Center(
                  child: Text(
                    '没有匹配的简约图标',
                    style:
                        TextStyle(color: scheme.onSurfaceVariant, fontSize: 13.5),
                  ),
                )
              : GridView.builder(
                  gridDelegate: const SliverGridDelegateWithMaxCrossAxisExtent(
                    maxCrossAxisExtent: 92,
                    mainAxisSpacing: 10,
                    crossAxisSpacing: 8,
                    childAspectRatio: 0.9,
                  ),
                  itemCount: filtered.length,
                  itemBuilder: (_, index) {
                    final opt = filtered[index];
                    return InkWell(
                      onTap: () => _selectPreset(opt),
                      borderRadius: BorderRadius.circular(14),
                      child: Padding(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 4, vertical: 6),
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Builder(
                              builder: (_) {
                                final mascot = switch (opt.key) {
                                  'cartoon_cloud' =>
                                    ThemePresetPreference.cinnamoroll,
                                  'cartoon_strawberry' =>
                                    ThemePresetPreference.strawberrySouffle,
                                  'cartoon_kuromi' =>
                                    ThemePresetPreference.blackberryKuromi,
                                  'cartoon_pudding' =>
                                    ThemePresetPreference.caramelPudding,
                                  _ => null,
                                };
                                if (mascot != null) {
                                  return CartoonMascotBadge(
                                    preset: mascot,
                                    size: 46,
                                  );
                                }
                                return Container(
                                  width: 46,
                                  height: 46,
                                  decoration: BoxDecoration(
                                    color:
                                        effectiveAccent.withValues(alpha: 0.12),
                                    borderRadius: BorderRadius.circular(13),
                                  ),
                                  child: Icon(
                                    opt.icon,
                                    color: effectiveAccent,
                                    size: 24,
                                  ),
                                );
                              },
                            ),
                            const SizedBox(height: 6),
                            Text(
                              opt.label,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                fontSize: 11.5,
                                fontWeight: FontWeight.w500,
                              ),
                            ),
                          ],
                        ),
                      ),
                    );
                  },
                ),
        ),
      ],
    );
  }

  Widget _buildInstalledAppsGrid(ColorScheme scheme) {
    if (!widget.service.isSupported) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(
                Icons.android_rounded,
                size: 46,
                color: scheme.onSurfaceVariant,
              ),
              const SizedBox(height: 10),
              const Text(
                '仅 Android 设备可读取本机已安装应用',
                textAlign: TextAlign.center,
                style: TextStyle(fontWeight: FontWeight.w600, fontSize: 15),
              ),
              const SizedBox(height: 6),
              Text(
                '可先切换上方「简约图标」挑选内置矢量图标。',
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontSize: 12.5,
                  color: scheme.onSurfaceVariant,
                ),
              ),
            ],
          ),
        ),
      );
    }

    return FutureBuilder<List<InstalledAppInfo>>(
      future: _appsFuture,
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Center(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                CircularProgressIndicator(),
                SizedBox(height: 12),
                Text('正在读取本机应用列表...'),
              ],
            ),
          );
        }

        final allApps = snapshot.data ?? const [];
        final q = _searchCtrl.text.trim().toLowerCase();
        final apps = q.isEmpty
            ? allApps
            : allApps
                .where((a) =>
                    a.appName.toLowerCase().contains(q) ||
                    a.packageName.toLowerCase().contains(q))
                .toList();

        if (apps.isEmpty) {
          return Center(
            child: Text(
              allApps.isEmpty
                  ? '未获取到可启动应用，可切换「简约图标」标签选择'
                  : '没有匹配「${_searchCtrl.text.trim()}」的应用',
              style: TextStyle(
                color: scheme.onSurfaceVariant,
                fontSize: 13.5,
              ),
            ),
          );
        }

        return GridView.builder(
          gridDelegate: const SliverGridDelegateWithMaxCrossAxisExtent(
            maxCrossAxisExtent: 98,
            mainAxisSpacing: 10,
            crossAxisSpacing: 8,
            childAspectRatio: 0.82,
          ),
          itemCount: apps.length,
          itemBuilder: (_, index) {
            final app = apps[index];
            return _InstalledAppTile(
              app: app,
              service: widget.service,
              onTap: () => _selectApp(app),
            );
          },
        );
      },
    );
  }
}

class _InstalledAppTile extends StatefulWidget {
  final InstalledAppInfo app;
  final InstalledAppsService service;
  final VoidCallback onTap;

  const _InstalledAppTile({
    required this.app,
    required this.service,
    required this.onTap,
  });

  @override
  State<_InstalledAppTile> createState() => _InstalledAppTileState();
}

class _InstalledAppTileState extends State<_InstalledAppTile> {
  late Future<Uint8List?> _iconFuture;

  @override
  void initState() {
    super.initState();
    _iconFuture = widget.service.getAppIconBytes(widget.app.packageName);
  }

  @override
  void didUpdateWidget(covariant _InstalledAppTile oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.app.packageName != widget.app.packageName) {
      _iconFuture = widget.service.getAppIconBytes(widget.app.packageName);
    }
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;

    return InkWell(
      onTap: widget.onTap,
      borderRadius: BorderRadius.circular(14),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 6),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            FutureBuilder<Uint8List?>(
              future: _iconFuture,
              builder: (_, snap) {
                final bytes = snap.data;
                return Container(
                  width: 48,
                  height: 48,
                  decoration: BoxDecoration(
                    color: scheme.surfaceContainerHighest,
                    borderRadius: BorderRadius.circular(13),
                    border: Border.all(color: scheme.outline),
                  ),
                  clipBehavior: Clip.antiAlias,
                  child: bytes != null && bytes.isNotEmpty
                      ? Image.memory(bytes, fit: BoxFit.cover)
                      : Icon(
                          Icons.apps_rounded,
                          color: scheme.onSurfaceVariant,
                          size: 24,
                        ),
                );
              },
            ),
            const SizedBox(height: 6),
            Text(
              widget.app.appName,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              textAlign: TextAlign.center,
              style: const TextStyle(
                fontSize: 11.5,
                height: 1.2,
                fontWeight: FontWeight.w500,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

import 'dart:convert';
import 'dart:typed_data';

import 'package:material_ui/material_ui.dart';

import '../core/services/installed_apps_service.dart';

class AppIconPickResult {
  final String? iconBase64;
  final String? packageName;
  final String? appName;
  final bool cleared;

  const AppIconPickResult({
    this.iconBase64,
    this.packageName,
    this.appName,
    this.cleared = false,
  });
}

Future<AppIconPickResult?> showAppIconPickerSheet(
  BuildContext context, {
  InstalledAppsService? service,
  bool hasCustomIcon = false,
}) {
  return showModalBottomSheet<AppIconPickResult>(
    context: context,
    isScrollControlled: true,
    showDragHandle: true,
    builder: (ctx) => _AppIconPickerSheet(
      service: service ?? InstalledAppsService.instance,
      hasCustomIcon: hasCustomIcon,
    ),
  );
}

class _AppIconPickerSheet extends StatefulWidget {
  final InstalledAppsService service;
  final bool hasCustomIcon;

  const _AppIconPickerSheet({
    required this.service,
    required this.hasCustomIcon,
  });

  @override
  State<_AppIconPickerSheet> createState() => _AppIconPickerSheetState();
}

class _AppIconPickerSheetState extends State<_AppIconPickerSheet> {
  final _searchCtrl = TextEditingController();
  late Future<List<InstalledAppInfo>> _appsFuture;
  bool _picking = false;

  @override
  void initState() {
    super.initState();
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

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final maxH = MediaQuery.sizeOf(context).height * 0.78;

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
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        '选择本机应用图标',
                        style: Theme.of(context).textTheme.titleLarge?.copyWith(
                              fontWeight: FontWeight.w700,
                            ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        '从设备已安装应用中读取图标作为资产头像',
                        style: TextStyle(
                          fontSize: 12.5,
                          color: scheme.onSurfaceVariant,
                        ),
                      ),
                    ],
                  ),
                ),
                if (widget.hasCustomIcon)
                  TextButton(
                    onPressed: () => Navigator.of(context).pop(
                      const AppIconPickResult(cleared: true),
                    ),
                    child: const Text('恢复默认'),
                  ),
              ],
            ),
            const SizedBox(height: 12),
            TextField(
              controller: _searchCtrl,
              onChanged: (_) => setState(() {}),
              decoration: InputDecoration(
                hintText: '搜索应用名称或包名（如：微信、Alipay、Chrome）...',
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
              child: !widget.service.isSupported
                  ? Center(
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
                              '仅 Android 设备支持读取本机已安装应用列表',
                              textAlign: TextAlign.center,
                              style: TextStyle(
                                fontWeight: FontWeight.w600,
                                fontSize: 15,
                              ),
                            ),
                            const SizedBox(height: 6),
                            Text(
                              '在 Android 手机端选择并保存后，所选应用图标也会随密文同步到其他平台显示。',
                              textAlign: TextAlign.center,
                              style: TextStyle(
                                fontSize: 12.5,
                                color: scheme.onSurfaceVariant,
                              ),
                            ),
                          ],
                        ),
                      ),
                    )
                  : FutureBuilder<List<InstalledAppInfo>>(
                      future: _appsFuture,
                      builder: (context, snapshot) {
                        if (snapshot.connectionState ==
                            ConnectionState.waiting) {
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
                                  ? '未获取到可启动应用，请检查系统应用列表权限'
                                  : '没有匹配「${_searchCtrl.text.trim()}」的应用',
                              style: TextStyle(
                                color: scheme.onSurfaceVariant,
                                fontSize: 13.5,
                              ),
                            ),
                          );
                        }

                        return GridView.builder(
                          gridDelegate:
                              const SliverGridDelegateWithMaxCrossAxisExtent(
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
                    ),
            ),
          ],
        ),
      ),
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

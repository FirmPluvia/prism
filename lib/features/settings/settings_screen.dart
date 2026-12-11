import 'dart:convert';
import 'dart:typed_data';

import 'package:file_picker/file_picker.dart';
import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';
import 'package:prism_ui/prism_ui.dart' as pui;

import '../../core/constants/app_theme.dart';
import '../../core/crypto/vault_crypto.dart';
import '../../core/models/webdav_config.dart';
import '../../core/state/vault_controller.dart';
import '../../core/storage/vault_storage.dart';
import '../../core/utils/clipboard_helper.dart';

class SettingsScreen extends StatefulWidget {
  final VaultController controller;
  final double topInset;
  final double bottomInset;

  const SettingsScreen({
    super.key,
    required this.controller,
    this.topInset = 0,
    this.bottomInset = 24,
  });

  @override
  State<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends State<SettingsScreen> {
  late bool _webDavEnabled;
  late WebDavPreset _preset;
  late TextEditingController _urlCtrl;
  late TextEditingController _userCtrl;
  late TextEditingController _passCtrl;
  late TextEditingController _dirCtrl;
  late TextEditingController _fileCtrl;
  late bool _autoSync;
  bool _obscureDavPass = true;
  String? _testFeedback;
  bool _testOk = false;
  bool _testing = false;

  @override
  void initState() {
    super.initState();
    final cfg = widget.controller.webDavConfig;
    _webDavEnabled = cfg.enabled;
    _preset = cfg.preset;
    _urlCtrl = TextEditingController(text: cfg.serverUrl);
    _userCtrl = TextEditingController(text: cfg.username);
    _passCtrl = TextEditingController(text: cfg.password);
    _dirCtrl = TextEditingController(text: cfg.remoteDirectory);
    _fileCtrl = TextEditingController(text: cfg.remoteFileName);
    _autoSync = cfg.autoSyncOnSave;
  }

  @override
  void dispose() {
    _urlCtrl.dispose();
    _userCtrl.dispose();
    _passCtrl.dispose();
    _dirCtrl.dispose();
    _fileCtrl.dispose();
    super.dispose();
  }

  WebDavConfig _buildConfigFromInputs({bool? enabledOverride}) {
    return widget.controller.webDavConfig.copyWith(
      enabled: enabledOverride ?? _webDavEnabled,
      preset: _preset,
      serverUrl: _urlCtrl.text.trim(),
      username: _userCtrl.text.trim(),
      password: _passCtrl.text,
      remoteDirectory: _dirCtrl.text.trim(),
      remoteFileName: _fileCtrl.text.trim().isEmpty
          ? 'vault.prism'
          : _fileCtrl.text.trim(),
      autoSyncOnSave: _autoSync,
    );
  }

  Future<void> _toggleWebDav(bool value) async {
    setState(() => _webDavEnabled = value);
    final cfg = _buildConfigFromInputs(enabledOverride: value);
    await widget.controller.saveWebDavConfig(cfg);
  }

  Future<void> _saveWebDavConfig() async {
    final cfg = _buildConfigFromInputs();
    await widget.controller.saveWebDavConfig(cfg);
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('已加密保存 WebDAV 配置')),
    );
  }

  Future<void> _testConnection() async {
    setState(() {
      _testing = true;
      _testFeedback = null;
    });
    final cfg = _buildConfigFromInputs();
    final res = await widget.controller.testWebDav(cfg);
    if (!mounted) return;
    setState(() {
      _testing = false;
      _testOk = res.ok;
      _testFeedback = res.message;
    });
  }

  Future<void> _syncNow() async {
    final cfg = _buildConfigFromInputs();
    await widget.controller.saveWebDavConfig(cfg);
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

  Future<void> _exportFile() async {
    final payload = await widget.controller.exportEncryptedPayload();
    final stamp = DateFormat('yyyyMMdd_HHmm').format(DateTime.now());
    final bytes = Uint8List.fromList(utf8.encode(payload));
    final savedUri = await FilePicker.saveFile(
      dialogTitle: '导出加密备份 (.prism)',
      fileName: 'prism_backup_$stamp.prism',
      bytes: bytes,
    );
    if (!mounted) return;
    if (savedUri != null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('已导出端到端加密 .prism 备份文件')),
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
      dialogTitle: '选择棱镜 (.prism) 备份文件',
      type: FileType.any,
    );
    if (picked == null || !mounted) return;
    final bytes = await picked.readAsBytes();
    final content = utf8.decode(bytes);
    if (!mounted) return;
    await _runImportDialog(content);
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
                Text(err!,
                    style: TextStyle(color: Theme.of(ctx).colorScheme.error)),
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
          '这将永久删除本设备上的本地加密保险库与 WebDAV 凭据（不会删除远端 WebDAV 上的文件）。请确保你已做好备份！',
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
    }
  }

  @override
  Widget build(BuildContext context) {
    final ctrl = widget.controller;
    final prefs = ctrl.prefs;
    final scheme = Theme.of(context).colorScheme;
    final lastSync = ctrl.webDavConfig.lastSyncAt;

    return ListView(
      padding: EdgeInsets.fromLTRB(
        16,
        widget.topInset + 8,
        16,
        widget.bottomInset + 28,
      ),
      children: [
        // WebDAV Sync Card (collapsed & off by default)
        Card(
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                InkWell(
                  borderRadius: BorderRadius.circular(12),
                  onTap: () => _toggleWebDav(!_webDavEnabled),
                  child: Row(
                    children: [
                      Container(
                        width: 40,
                        height: 40,
                        decoration: BoxDecoration(
                          color: PrismColors.cyanAccent.withValues(alpha: 0.12),
                          borderRadius: BorderRadius.circular(11),
                        ),
                        child: Icon(
                          _webDavEnabled
                              ? Icons.cloud_sync_rounded
                              : Icons.cloud_off_outlined,
                          color: _webDavEnabled
                              ? PrismColors.cyanAccent
                              : scheme.onSurfaceVariant,
                          size: 21,
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Text(
                              'WebDAV 云端加密同步',
                              style: TextStyle(
                                fontSize: 16,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                            const SizedBox(height: 2),
                            Text(
                              _webDavEnabled
                                  ? '已开启 · ${_preset.label}'
                                  : '已关闭 · 点击开启并配置',
                              style: TextStyle(
                                fontSize: 12.5,
                                color: _webDavEnabled
                                    ? scheme.secondary
                                    : scheme.onSurfaceVariant,
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(width: 10),
                      pui.Switch(
                        value: _webDavEnabled,
                        onChanged: _toggleWebDav,
                      ),
                    ],
                  ),
                ),
                AnimatedSize(
                  duration: const Duration(milliseconds: 220),
                  curve: Curves.easeOutCubic,
                  alignment: Alignment.topCenter,
                  child: _webDavEnabled
                      ? Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                      const SizedBox(height: 12),
                      const Divider(height: 1),
                      const SizedBox(height: 12),
                      Text(
                        '保险库始终先在本地使用 AES-256-GCM 加密，仅密文文件 vault.prism 会上传至 WebDAV 服务器。',
                        style: TextStyle(
                          fontSize: 12.5,
                          color: scheme.onSurfaceVariant,
                        ),
                      ),
                      const SizedBox(height: 12),
                      Wrap(
                        spacing: 8,
                        runSpacing: 6,
                        children: WebDavPreset.values.map((p) {
                          return ChoiceChip(
                            label: Text(p.label),
                            selected: _preset == p,
                            onSelected: (_) => setState(() {
                              _preset = p;
                              _urlCtrl.text = p.defaultServerUrl;
                              if (_dirCtrl.text.trim().isEmpty) {
                                _dirCtrl.text = p.defaultDirectory;
                              }
                            }),
                          );
                        }).toList(),
                      ),
                      const SizedBox(height: 8),
                      Text(
                        _preset.helperTip,
                        style: TextStyle(fontSize: 12, color: scheme.secondary),
                      ),
                      const SizedBox(height: 12),
                      TextField(
                        controller: _urlCtrl,
                        decoration:
                            const InputDecoration(labelText: 'WebDAV 服务器地址'),
                      ),
                      const SizedBox(height: 10),
                      Row(
                        children: [
                          Expanded(
                            child: TextField(
                              controller: _userCtrl,
                              decoration:
                                  const InputDecoration(labelText: '用户名 / 邮箱'),
                            ),
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: TextField(
                              controller: _passCtrl,
                              obscureText: _obscureDavPass,
                              decoration: InputDecoration(
                                labelText: '应用密码',
                                suffixIcon: IconButton(
                                  onPressed: () => setState(() =>
                                      _obscureDavPass = !_obscureDavPass),
                                  icon: Icon(_obscureDavPass
                                      ? Icons.visibility_outlined
                                      : Icons.visibility_off_outlined),
                                ),
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 10),
                      Row(
                        children: [
                          Expanded(
                            child: TextField(
                              controller: _dirCtrl,
                              decoration:
                                  const InputDecoration(labelText: '远端目录名'),
                            ),
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: TextField(
                              controller: _fileCtrl,
                              decoration:
                                  const InputDecoration(labelText: '远端文件名'),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 6),
                      _PrismSwitchRow(
                        title: '每次修改资产后自动同步',
                        value: _autoSync,
                        onChanged: (v) => setState(() => _autoSync = v),
                      ),
                      if (_testFeedback != null) ...[
                        const SizedBox(height: 6),
                        Container(
                          width: double.infinity,
                          padding: const EdgeInsets.all(10),
                          decoration: BoxDecoration(
                            color: (_testOk
                                    ? PrismColors.emeraldAccent
                                    : PrismColors.roseAccent)
                                .withValues(alpha: 0.12),
                            borderRadius: BorderRadius.circular(10),
                          ),
                          child: Text(
                            _testFeedback!,
                            style: TextStyle(
                              fontSize: 12.5,
                              color: _testOk
                                  ? PrismColors.emeraldAccent
                                  : PrismColors.roseAccent,
                            ),
                          ),
                        ),
                      ],
                      if (lastSync != null ||
                          ctrl.syncStatusMessage.isNotEmpty) ...[
                        const SizedBox(height: 8),
                        Text(
                          [
                            if (lastSync != null)
                              '最近同步：${DateFormat('yyyy-MM-dd HH:mm').format(lastSync.toLocal())}',
                            if (ctrl.syncStatusMessage.isNotEmpty)
                              ctrl.syncStatusMessage,
                          ].join(' · '),
                          style: TextStyle(
                            fontSize: 12,
                            color: scheme.onSurfaceVariant,
                          ),
                        ),
                      ],
                      const SizedBox(height: 12),
                      Wrap(
                        spacing: 10,
                        runSpacing: 8,
                        children: [
                          OutlinedButton.icon(
                            onPressed: _testing ? null : _testConnection,
                            icon: _testing
                                ? const SizedBox(
                                    width: 15,
                                    height: 15,
                                    child: CircularProgressIndicator(
                                        strokeWidth: 2),
                                  )
                                : const Icon(Icons.network_check_rounded,
                                    size: 18),
                            label: const Text('测试连接'),
                          ),
                          FilledButton.tonalIcon(
                            onPressed: _saveWebDavConfig,
                            icon: const Icon(Icons.save_outlined, size: 18),
                            label: const Text('保存配置'),
                          ),
                          FilledButton.icon(
                            onPressed: ctrl.syncPhase == SyncPhase.syncing
                                ? null
                                : _syncNow,
                            icon: const Icon(Icons.sync_rounded, size: 18),
                            label: const Text('立即双向同步'),
                          ),
                        ],
                      ),
                    ],
                  )
                      : const SizedBox.shrink(),
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 14),

        // Encrypted Backup Card
        Card(
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Row(
                  children: [
                    Icon(Icons.backup_outlined,
                        color: PrismColors.indigoAccent, size: 22),
                    SizedBox(width: 8),
                    Text(
                      '离线加密备份与恢复 (.prism)',
                      style:
                          TextStyle(fontSize: 16, fontWeight: FontWeight.w700),
                    ),
                  ],
                ),
                const SizedBox(height: 6),
                Text(
                  '导出的 .prism 文件或文本采用 PBKDF2 + AES-256-GCM 完整加密，可安全存放于个人网盘或移动硬盘。',
                  style: TextStyle(fontSize: 12.5, color: scheme.onSurfaceVariant),
                ),
                const SizedBox(height: 14),
                Wrap(
                  spacing: 10,
                  runSpacing: 8,
                  children: [
                    FilledButton.tonalIcon(
                      onPressed: _exportFile,
                      icon: const Icon(Icons.file_download_outlined, size: 18),
                      label: const Text('导出 .prism 文件'),
                    ),
                    OutlinedButton.icon(
                      onPressed: _copyBackupPayload,
                      icon: const Icon(Icons.copy_all_rounded, size: 18),
                      label: const Text('复制加密备份文本'),
                    ),
                    OutlinedButton.icon(
                      onPressed: _importBackupFile,
                      icon: const Icon(Icons.file_upload_outlined, size: 18),
                      label: const Text('导入 .prism 文件'),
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
        const SizedBox(height: 14),

        // Security & Appearance Card
        Card(
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Row(
                  children: [
                    Icon(Icons.security_update_good_outlined,
                        color: PrismColors.emeraldAccent, size: 22),
                    SizedBox(width: 8),
                    Text(
                      '安全策略与界面外观',
                      style:
                          TextStyle(fontSize: 16, fontWeight: FontWeight.w700),
                    ),
                  ],
                ),
                const SizedBox(height: 14),
                Text(
                  '主题风格',
                  style: TextStyle(
                    fontSize: 12.5,
                    fontWeight: FontWeight.w600,
                    color: scheme.onSurfaceVariant,
                  ),
                ),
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
                const SizedBox(height: 14),
                Text(
                  '液态玻璃质感',
                  style: TextStyle(
                    fontSize: 12.5,
                    fontWeight: FontWeight.w600,
                    color: scheme.onSurfaceVariant,
                  ),
                ),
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
                  '借鉴 FlClash 同款实时折射玻璃，低配设备可切至标准或关闭',
                  style: TextStyle(
                    fontSize: 11.5,
                    color: scheme.onSurfaceVariant,
                  ),
                ),
                const SizedBox(height: 14),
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
                          prefs.copyWith(autoLockMinutes: v));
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
                            final res = await ctrl.enableBiometricUnlock();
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
                              const SnackBar(content: Text('已关闭系统生物识别解锁')),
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
                  title: '防截屏与多任务预览保护',
                  subtitle: '阻止系统截图与后台多任务预览泄露敏感信息（Android）',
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
                const Divider(height: 24),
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
                      onPressed: () async {
                        await ctrl.loadSampleData();
                        if (!context.mounted) return;
                        ScaffoldMessenger.of(context).showSnackBar(
                          const SnackBar(content: Text('已导入示例资产与关联数据')),
                        );
                      },
                      icon: const Icon(Icons.auto_awesome_outlined, size: 18),
                      label: const Text('补充示例数据'),
                    ),
                    OutlinedButton.icon(
                      style: OutlinedButton.styleFrom(
                        foregroundColor: scheme.error,
                      ),
                      onPressed: _confirmWipeVault,
                      icon: const Icon(Icons.delete_forever_outlined, size: 18),
                      label: const Text('清空本地保险库'),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 16),
        Center(
          child: Text(
            '棱镜保险库 rev #${ctrl.document?.revision ?? 1} · ${ctrl.activeItems.length} 项资产 · ${ctrl.activeLinks.length} 条关联',
            style: TextStyle(
              fontSize: 12,
              color: scheme.onSurfaceVariant,
            ),
          ),
        ),
      ],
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

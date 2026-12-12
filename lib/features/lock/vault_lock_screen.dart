import 'dart:convert';
import 'dart:typed_data';

import 'package:file_picker/file_picker.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/constants/app_theme.dart';
import '../../core/crypto/password_generator.dart';
import '../../core/crypto/vault_crypto.dart';
import '../../core/state/vault_controller.dart';
import '../../widgets/cartoon_theme_decor.dart';
import '../../widgets/prism_logo.dart';

class VaultLockScreen extends StatefulWidget {
  final VaultController controller;

  const VaultLockScreen({super.key, required this.controller});

  @override
  State<VaultLockScreen> createState() => _VaultLockScreenState();
}

class _VaultLockScreenState extends State<VaultLockScreen> {
  final _passwordCtrl = TextEditingController();
  final _confirmCtrl = TextEditingController();
  bool _obscurePassword = true;
  bool _obscureConfirm = true;
  bool _autoBiometricAttempted = false;
  bool _biometricBusy = false;
  String? _errorText;

  @override
  void initState() {
    super.initState();
    final ctrl = widget.controller;
    if (ctrl.hasLocalVault &&
        ctrl.biometricEnabled &&
        ctrl.prefs.biometricAutoPrompt &&
        !ctrl.suppressAutoBiometric) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted && !_autoBiometricAttempted) {
          _autoBiometricAttempted = true;
          _unlockWithBiometric();
        }
      });
    }
  }

  @override
  void dispose() {
    _passwordCtrl.dispose();
    _confirmCtrl.dispose();
    super.dispose();
  }

  Future<void> _unlockWithBiometric() async {
    if (_biometricBusy || widget.controller.isBusy) return;
    setState(() {
      _biometricBusy = true;
      _errorText = null;
    });
    try {
      final res = await widget.controller.unlockWithBiometric();
      if (!mounted) return;
      if (!res.ok && !res.cancelled && res.message.isNotEmpty) {
        setState(() => _errorText = res.message);
      }
    } finally {
      if (mounted) setState(() => _biometricBusy = false);
    }
  }

  Future<void> _submit() async {
    final pwd = _passwordCtrl.text;
    setState(() => _errorText = null);

    if (widget.controller.hasLocalVault) {
      if (pwd.isEmpty) {
        setState(() => _errorText = '请输入主密码');
        return;
      }
      try {
        await widget.controller.unlock(pwd);
        _passwordCtrl.clear();
      } on VaultDecryptionException catch (e) {
        if (!mounted) return;
        setState(() => _errorText = e.message);
      } catch (e) {
        if (!mounted) return;
        setState(() => _errorText = '解锁失败：$e');
      }
      return;
    }

    // Creating a new vault
    if (pwd.length < 6) {
      setState(() => _errorText = '主密码至少需要 6 个字符');
      return;
    }
    if (pwd != _confirmCtrl.text) {
      setState(() => _errorText = '两次输入的主密码不一致');
      return;
    }

    try {
      await widget.controller.createVault(pwd, loadSample: false);
      _passwordCtrl.clear();
      _confirmCtrl.clear();
    } catch (e) {
      if (!mounted) return;
      setState(() => _errorText = '创建保险库失败：$e');
    }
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
      await _promptPasswordAndImport(zipBytes: bytes);
    } else {
      await _promptPasswordAndImport(payload: utf8.decode(bytes));
    }
  }

  Future<void> _pasteBackupPayload() async {
    final textCtrl = TextEditingController();
    final confirmed = await showDialog<String>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('粘贴加密备份内容'),
        content: TextField(
          controller: textCtrl,
          maxLines: 6,
          decoration: const InputDecoration(
            hintText: '请粘贴完整的 .prism JSON 密文...',
          ),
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
    if (confirmed == null || confirmed.isEmpty || !mounted) return;
    await _promptPasswordAndImport(payload: confirmed);
  }

  Future<void> _promptPasswordAndImport({
    String? payload,
    Uint8List? zipBytes,
  }) async {
    final pwdCtrl = TextEditingController();
    final pwd = await showDialog<String>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('输入备份文件主密码'),
        content: TextField(
          controller: pwdCtrl,
          obscureText: true,
          autofocus: true,
          decoration: const InputDecoration(
            labelText: '备份主密码',
          ),
          onSubmitted: (v) => Navigator.of(ctx).pop(v),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(),
            child: const Text('取消'),
          ),
          FilledButton(
            onPressed: () => Navigator.of(ctx).pop(pwdCtrl.text),
            child: const Text('解密导入'),
          ),
        ],
      ),
    );
    pwdCtrl.dispose();
    if (pwd == null || pwd.isEmpty || !mounted) return;

    try {
      final msg = zipBytes != null
          ? await widget.controller.importBackupZip(
              zipBytes,
              pwd,
              mergeWithCurrent: false,
            )
          : await widget.controller.importEncryptedPayload(
              payload!,
              pwd,
              mergeWithCurrent: false,
            );
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(msg)),
      );
    } catch (e) {
      if (!mounted) return;
      setState(() => _errorText = e.toString());
    }
  }

  @override
  Widget build(BuildContext context) {
    final isCreating = !widget.controller.hasLocalVault;
    final scheme = Theme.of(context).colorScheme;
    final analysis = PasswordGenerator.analyzeStrength(_passwordCtrl.text);

    Color strengthColor;
    switch (analysis.strength) {
      case PasswordStrength.weak:
        strengthColor = PrismColors.roseAccent;
      case PasswordStrength.fair:
        strengthColor = PrismColors.amberAccent;
      case PasswordStrength.strong:
        strengthColor = PrismColors.cyanAccent;
      case PasswordStrength.veryStrong:
        strengthColor = PrismColors.emeraldAccent;
    }

    final isDark = Theme.of(context).brightness == Brightness.dark;
    final cardShape = RoundedSuperellipseBorder(
      borderRadius: BorderRadius.circular(28),
      side: BorderSide(color: scheme.outline, width: 0.9),
    );

    return Scaffold(
      body: Stack(
        children: [
          Positioned.fill(
            child: DecoratedBox(
              decoration: BoxDecoration(
                gradient: RadialGradient(
                  center: const Alignment(0, -0.45),
                  radius: 1.05,
                  colors: isDark
                      ? [
                          PrismColors.indigoAccent.withValues(alpha: 0.14),
                          PrismColors.obsidianBg,
                        ]
                      : [
                          const Color(0xFFE0ECFF).withValues(alpha: 0.65),
                          PrismColors.lightBg,
                        ],
                ),
              ),
            ),
          ),
          SafeArea(
            child: Stack(
              children: [
                CartoonAmbientBackdrop(
                  preset: widget.controller.prefs.themePreset,
                  isDark: isDark,
                ),
                Center(
                  child: SingleChildScrollView(
                    padding: const EdgeInsets.all(24),
                    child: ConstrainedBox(
                      constraints: const BoxConstraints(maxWidth: 440),
                      child: Card(
                        shape: cardShape,
                        child: Padding(
                          padding: const EdgeInsets.all(24),
                          child: Column(
                            mainAxisSize: MainAxisSize.min,
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                              Center(
                                child: widget.controller.prefs.themePreset
                                        .isCartoon
                                    ? CartoonMascotBadge(
                                        preset: widget
                                            .controller.prefs.themePreset,
                                        size: 76,
                                      )
                                    : const PrismLogo(size: 72),
                              ),
                              const SizedBox(height: 16),
                          Text(
                            '棱镜',
                            textAlign: TextAlign.center,
                            style: Theme.of(context)
                                .textTheme
                                .headlineSmall
                                ?.copyWith(fontWeight: FontWeight.w800),
                          ),
                          const SizedBox(height: 6),
                          Text(
                            isCreating
                                ? '创建本地端到端加密资产保险库'
                                : '保险库已锁定，输入主密码解密',
                            textAlign: TextAlign.center,
                            style: TextStyle(
                              color: scheme.onSurfaceVariant,
                              fontSize: 13.5,
                            ),
                          ),
                          const SizedBox(height: 24),
                          TextField(
                            controller: _passwordCtrl,
                            obscureText: _obscurePassword,
                            autofocus: true,
                            onChanged: (_) => setState(() {}),
                            onSubmitted: (_) => isCreating ? null : _submit(),
                            decoration: InputDecoration(
                              labelText: isCreating ? '设置主密码' : '主密码',
                              prefixIcon:
                                  const Icon(Icons.lock_outline_rounded),
                              suffixIcon: IconButton(
                                onPressed: () => setState(
                                    () => _obscurePassword = !_obscurePassword),
                                icon: Icon(_obscurePassword
                                    ? Icons.visibility_outlined
                                    : Icons.visibility_off_outlined),
                              ),
                            ),
                          ),
                          CartoonPasswordDots(
                            length: _passwordCtrl.text.length,
                            preset: widget.controller.prefs.themePreset,
                          ),
                          if (isCreating) ...[
                            const SizedBox(height: 10),
                            ClipRRect(
                              borderRadius: BorderRadius.circular(4),
                              child: LinearProgressIndicator(
                                value: _passwordCtrl.text.isEmpty
                                    ? 0
                                    : analysis.strength.progress,
                                minHeight: 5,
                                color: strengthColor,
                                backgroundColor: scheme.outlineVariant,
                              ),
                            ),
                            const SizedBox(height: 4),
                            Text(
                              _passwordCtrl.text.isEmpty
                                  ? '主密码仅在本地派生 AES-256 密钥，切勿遗忘'
                                  : '强度：${analysis.strength.label}（${analysis.hint}）',
                              style: TextStyle(
                                fontSize: 12,
                                color: _passwordCtrl.text.isEmpty
                                    ? scheme.onSurfaceVariant
                                    : strengthColor,
                              ),
                            ),
                            if (_passwordCtrl.text.isNotEmpty &&
                                analysis.findings.isNotEmpty) ...[
                              const SizedBox(height: 3),
                              Text(
                                '风险提示：${analysis.findings.join(' · ')}',
                                style: TextStyle(
                                  fontSize: 11.5,
                                  color: strengthColor,
                                ),
                              ),
                            ],
                            const SizedBox(height: 14),
                            TextField(
                              controller: _confirmCtrl,
                              obscureText: _obscureConfirm,
                              onSubmitted: (_) => _submit(),
                              decoration: InputDecoration(
                                labelText: '确认主密码',
                                prefixIcon:
                                    const Icon(Icons.verified_user_outlined),
                                suffixIcon: IconButton(
                                  onPressed: () => setState(
                                      () => _obscureConfirm = !_obscureConfirm),
                                  icon: Icon(_obscureConfirm
                                      ? Icons.visibility_outlined
                                      : Icons.visibility_off_outlined),
                                ),
                              ),
                            ),
                          ],
                          if (_errorText != null) ...[
                            const SizedBox(height: 12),
                            Container(
                              padding: const EdgeInsets.all(10),
                              decoration: BoxDecoration(
                                color: scheme.error.withValues(alpha: 0.12),
                                borderRadius: BorderRadius.circular(12),
                                border: Border.all(
                                  color: scheme.error.withValues(alpha: 0.4),
                                ),
                              ),
                              child: Text(
                                _errorText!,
                                style: TextStyle(
                                  color: scheme.error,
                                  fontSize: 12.5,
                                ),
                              ),
                            ),
                          ],
                          const SizedBox(height: 18),
                          FilledButton.icon(
                            onPressed:
                                widget.controller.isBusy ? null : _submit,
                            style: FilledButton.styleFrom(
                              padding: const EdgeInsets.symmetric(vertical: 14),
                            ),
                            icon: widget.controller.isBusy
                                ? const SizedBox(
                                    width: 18,
                                    height: 18,
                                    child: CircularProgressIndicator(
                                        strokeWidth: 2),
                                  )
                                : Icon(isCreating
                                    ? Icons.add_moderator_rounded
                                    : Icons.lock_open_rounded),
                            label: Text(
                              widget.controller.isBusy
                                  ? '正在处理密钥...'
                                  : (isCreating ? '创建并进入保险库' : '解锁保险库'),
                            ),
                          ),
                          if (!isCreating &&
                              widget.controller.biometricEnabled) ...[
                            const SizedBox(height: 10),
                            OutlinedButton.icon(
                              onPressed: (_biometricBusy ||
                                      widget.controller.isBusy)
                                  ? null
                                  : _unlockWithBiometric,
                              style: OutlinedButton.styleFrom(
                                padding:
                                    const EdgeInsets.symmetric(vertical: 13),
                              ),
                              icon: _biometricBusy
                                  ? const SizedBox(
                                      width: 17,
                                      height: 17,
                                      child: CircularProgressIndicator(
                                          strokeWidth: 2),
                                    )
                                  : const Icon(Icons.fingerprint_rounded,
                                      size: 22),
                              label: Text(
                                _biometricBusy
                                    ? '正在验证生物识别...'
                                    : '指纹 / 面容解锁',
                              ),
                            ),
                          ],
                          const SizedBox(height: 14),
                          const Divider(),
                          const SizedBox(height: 8),
                          Wrap(
                            alignment: WrapAlignment.center,
                            spacing: 8,
                            runSpacing: 4,
                            children: [
                              TextButton.icon(
                                onPressed: widget.controller.isBusy
                                    ? null
                                    : _importBackupFile,
                                icon: const Icon(Icons.file_open_outlined,
                                    size: 17),
                                label: const Text('导入 .prism 文件'),
                              ),
                              TextButton.icon(
                                onPressed: widget.controller.isBusy
                                    ? null
                                    : _pasteBackupPayload,
                                icon: const Icon(Icons.paste_rounded, size: 17),
                                label: const Text('粘贴密文恢复'),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

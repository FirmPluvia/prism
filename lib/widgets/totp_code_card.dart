import 'dart:async';

import 'package:material_ui/material_ui.dart';

import '../core/crypto/totp_service.dart';
import '../core/utils/clipboard_helper.dart';

class TotpCodeCard extends StatefulWidget {
  final String secretOrUri;
  final String title;
  final bool privacyMask;
  final bool autoClearClipboard;
  final VoidCallback? onTap;

  const TotpCodeCard({
    super.key,
    required this.secretOrUri,
    this.title = '动态口令 (2FA / TOTP)',
    this.privacyMask = false,
    this.autoClearClipboard = true,
    this.onTap,
  });

  @override
  State<TotpCodeCard> createState() => _TotpCodeCardState();
}

class _TotpCodeCardState extends State<TotpCodeCard> {
  Timer? _timer;
  TotpSnapshot? _snapshot;
  bool _invalid = false;
  bool _tempReveal = false;

  @override
  void initState() {
    super.initState();
    _refresh();
    _timer = Timer.periodic(const Duration(seconds: 1), (_) => _refresh());
  }

  @override
  void didUpdateWidget(covariant TotpCodeCard oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.secretOrUri != widget.secretOrUri) {
      _refresh();
    }
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  Future<void> _refresh() async {
    final snap = await TotpService.generateCode(widget.secretOrUri);
    if (!mounted) return;
    setState(() {
      _snapshot = snap;
      _invalid = snap == null;
    });
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;

    if (_invalid) {
      return Card(
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: Row(
            children: [
              Icon(Icons.warning_amber_rounded, color: scheme.error),
              const SizedBox(width: 10),
              const Expanded(
                child: Text(
                  'TOTP 密钥格式无效（需 Base32 密钥或 otpauth:// URI）',
                  style: TextStyle(fontSize: 13),
                ),
              ),
            ],
          ),
        ),
      );
    }

    final snap = _snapshot;
    final masked = widget.privacyMask && !_tempReveal;
    final urgent = snap != null && snap.remainingSeconds <= 5;

    return Card(
      child: InkWell(
        borderRadius: BorderRadius.circular(18),
        onTap: widget.onTap ??
            (snap == null
                ? null
                : () => ClipboardHelper.copyText(
                      context,
                      label: '验证码',
                      value: snap.code,
                      isSensitive: true,
                      autoClear: widget.autoClearClipboard,
                    )),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
          child: Row(
            children: [
              SizedBox(
                width: 42,
                height: 42,
                child: Stack(
                  alignment: Alignment.center,
                  children: [
                    CircularProgressIndicator(
                      value: snap?.progress ?? 0,
                      strokeWidth: 3.5,
                      color: urgent ? scheme.error : scheme.secondary,
                      backgroundColor: scheme.outlineVariant,
                    ),
                    Text(
                      snap != null ? '${snap.remainingSeconds}' : '--',
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w700,
                        color: urgent ? scheme.error : scheme.onSurface,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      widget.title,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: 12.5,
                        color: scheme.onSurfaceVariant,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      snap == null
                          ? '计算中...'
                          : (masked ? '••• •••' : snap.formattedCode),
                      style: TextStyle(
                        fontSize: 22,
                        fontWeight: FontWeight.w800,
                        letterSpacing: 1.5,
                        fontFamily: 'monospace',
                        color: urgent ? scheme.error : scheme.secondary,
                      ),
                    ),
                  ],
                ),
              ),
              if (widget.privacyMask)
                IconButton(
                  tooltip: _tempReveal ? '隐藏验证码' : '临时显示',
                  onPressed: () => setState(() => _tempReveal = !_tempReveal),
                  icon: Icon(
                    _tempReveal
                        ? Icons.visibility_off_outlined
                        : Icons.visibility_outlined,
                    size: 20,
                  ),
                ),
              IconButton(
                tooltip: '复制动态码',
                onPressed: snap == null
                    ? null
                    : () => ClipboardHelper.copyText(
                          context,
                          label: '动态口令',
                          value: snap.code,
                          isSensitive: true,
                          autoClear: widget.autoClearClipboard,
                        ),
                icon: const Icon(Icons.copy_rounded, size: 19),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

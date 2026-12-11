import 'package:material_ui/material_ui.dart';

import '../core/constants/app_theme.dart';
import '../core/crypto/password_generator.dart';
import '../core/utils/clipboard_helper.dart';

class PasswordGeneratorPanel extends StatefulWidget {
  final ValueChanged<String>? onUsePassword;
  final String actionLabel;

  const PasswordGeneratorPanel({
    super.key,
    this.onUsePassword,
    this.actionLabel = '使用此密码',
  });

  @override
  State<PasswordGeneratorPanel> createState() => _PasswordGeneratorPanelState();
}

class _PasswordGeneratorPanelState extends State<PasswordGeneratorPanel> {
  int _length = 16;
  bool _uppercase = true;
  bool _lowercase = true;
  bool _digits = true;
  bool _symbols = true;
  bool _excludeAmbiguous = true;
  late String _password;

  @override
  void initState() {
    super.initState();
    _regenerate();
  }

  void _regenerate() {
    setState(() {
      _password = PasswordGenerator.generate(
        length: _length,
        uppercase: _uppercase,
        lowercase: _lowercase,
        digits: _digits,
        symbols: _symbols,
        excludeAmbiguous: _excludeAmbiguous,
      );
    });
  }

  Color _strengthColor(PasswordStrength s) {
    switch (s) {
      case PasswordStrength.weak:
        return PrismColors.roseAccent;
      case PasswordStrength.fair:
        return PrismColors.amberAccent;
      case PasswordStrength.strong:
        return PrismColors.cyanAccent;
      case PasswordStrength.veryStrong:
        return PrismColors.emeraldAccent;
    }
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final analysis = PasswordGenerator.analyzeStrength(_password);
    final strengthColor = _strengthColor(analysis.strength);

    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Container(
          width: double.infinity,
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            color: scheme.surface,
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: scheme.outline),
          ),
          child: Row(
            children: [
              Expanded(
                child: SelectableText(
                  _password,
                  style: const TextStyle(
                    fontFamily: 'monospace',
                    fontSize: 16,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
              IconButton(
                tooltip: '重新生成',
                onPressed: _regenerate,
                icon: const Icon(Icons.refresh_rounded),
              ),
              IconButton(
                tooltip: '复制密码',
                onPressed: () => ClipboardHelper.copyText(
                  context,
                  label: '生成的密码',
                  value: _password,
                  isSensitive: true,
                ),
                icon: const Icon(Icons.copy_rounded),
              ),
            ],
          ),
        ),
        const SizedBox(height: 10),
        ClipRRect(
          borderRadius: BorderRadius.circular(4),
          child: LinearProgressIndicator(
            value: analysis.strength.progress,
            minHeight: 6,
            color: strengthColor,
            backgroundColor: scheme.outlineVariant,
          ),
        ),
        const SizedBox(height: 6),
        Text(
          '强度：${analysis.strength.label} · 约 ${analysis.entropyBits.round()} bits',
          style: TextStyle(fontSize: 12, color: strengthColor),
        ),
        const SizedBox(height: 12),
        Row(
          children: [
            Text('长度：$_length 位'),
            Expanded(
              child: Slider(
                value: _length.toDouble(),
                min: 8,
                max: 32,
                divisions: 24,
                label: '$_length',
                onChanged: (v) {
                  _length = v.round();
                  _regenerate();
                },
              ),
            ),
          ],
        ),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            FilterChip(
              label: const Text('大写 A-Z'),
              selected: _uppercase,
              onSelected: (v) {
                if (!v && !_lowercase && !_digits && !_symbols) return;
                _uppercase = v;
                _regenerate();
              },
            ),
            FilterChip(
              label: const Text('小写 a-z'),
              selected: _lowercase,
              onSelected: (v) {
                if (!v && !_uppercase && !_digits && !_symbols) return;
                _lowercase = v;
                _regenerate();
              },
            ),
            FilterChip(
              label: const Text('数字 0-9'),
              selected: _digits,
              onSelected: (v) {
                if (!v && !_uppercase && !_lowercase && !_symbols) return;
                _digits = v;
                _regenerate();
              },
            ),
            FilterChip(
              label: const Text('符号 !@#'),
              selected: _symbols,
              onSelected: (v) {
                if (!v && !_uppercase && !_lowercase && !_digits) return;
                _symbols = v;
                _regenerate();
              },
            ),
            FilterChip(
              label: const Text('排除易混淆字符'),
              selected: _excludeAmbiguous,
              onSelected: (v) {
                _excludeAmbiguous = v;
                _regenerate();
              },
            ),
          ],
        ),
        if (widget.onUsePassword != null) ...[
          const SizedBox(height: 16),
          SizedBox(
            width: double.infinity,
            child: FilledButton.icon(
              onPressed: () => widget.onUsePassword!(_password),
              icon: const Icon(Icons.check_rounded),
              label: Text(widget.actionLabel),
            ),
          ),
        ],
      ],
    );
  }
}

Future<String?> showPasswordGeneratorSheet(BuildContext context) {
  return showModalBottomSheet<String>(
    context: context,
    isScrollControlled: true,
    showDragHandle: true,
    builder: (ctx) => Padding(
      padding: EdgeInsets.fromLTRB(
        20,
        4,
        20,
        24 + MediaQuery.of(ctx).viewInsets.bottom,
      ),
      child: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              '强密码生成器',
              style: Theme.of(ctx).textTheme.titleLarge?.copyWith(
                    fontWeight: FontWeight.w700,
                  ),
            ),
            const SizedBox(height: 14),
            PasswordGeneratorPanel(
              onUsePassword: (pwd) => Navigator.of(ctx).pop(pwd),
            ),
          ],
        ),
      ),
    ),
  );
}

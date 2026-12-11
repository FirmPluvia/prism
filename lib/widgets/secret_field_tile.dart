import 'package:material_ui/material_ui.dart';

import '../core/utils/clipboard_helper.dart';

class SecretFieldTile extends StatefulWidget {
  final String label;
  final String value;
  final bool isSensitive;
  final bool globalMask;
  final bool monospace;
  final bool autoClearClipboard;
  final IconData? leadingIcon;
  final Widget? trailingExtra;

  const SecretFieldTile({
    super.key,
    required this.label,
    required this.value,
    this.isSensitive = false,
    this.globalMask = false,
    this.monospace = false,
    this.autoClearClipboard = true,
    this.leadingIcon,
    this.trailingExtra,
  });

  @override
  State<SecretFieldTile> createState() => _SecretFieldTileState();
}

class _SecretFieldTileState extends State<SecretFieldTile> {
  bool _revealed = false;

  bool get _shouldMask =>
      (widget.isSensitive || widget.globalMask) && !_revealed;

  String get _maskedValue {
    if (widget.value.isEmpty) return '';
    final len = widget.value.length.clamp(6, 14);
    return '•' * len;
  }

  @override
  Widget build(BuildContext context) {
    if (widget.value.trim().isEmpty) {
      return const SizedBox.shrink();
    }
    final scheme = Theme.of(context).colorScheme;
    final canReveal = widget.isSensitive || widget.globalMask;

    final isMultilineCode = !_shouldMask && widget.value.contains('\n');

    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: Row(
        crossAxisAlignment: isMultilineCode
            ? CrossAxisAlignment.start
            : CrossAxisAlignment.center,
        children: [
          if (widget.leadingIcon != null) ...[
            Padding(
              padding: EdgeInsets.only(top: isMultilineCode ? 2 : 0),
              child: Icon(
                widget.leadingIcon,
                size: 18,
                color: scheme.onSurfaceVariant,
              ),
            ),
            const SizedBox(width: 10),
          ],
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  widget.label,
                  style: TextStyle(
                    fontSize: 12,
                    color: scheme.onSurfaceVariant,
                  ),
                ),
                SizedBox(height: isMultilineCode ? 6 : 2),
                if (isMultilineCode)
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(10),
                    decoration: BoxDecoration(
                      color: scheme.surfaceContainerHighest.withValues(alpha: 0.45),
                      borderRadius: BorderRadius.circular(10),
                      border: Border.all(color: scheme.outline),
                    ),
                    child: SelectableText(
                      widget.value,
                      style: const TextStyle(
                        fontSize: 12.5,
                        height: 1.45,
                        fontFamily: 'monospace',
                      ),
                    ),
                  )
                else
                  SelectableText(
                    _shouldMask ? _maskedValue : widget.value,
                    style: TextStyle(
                      fontSize: 14.5,
                      fontWeight: FontWeight.w500,
                      fontFamily: widget.monospace ? 'monospace' : null,
                    ),
                  ),
              ],
            ),
          ),
          if (widget.trailingExtra != null) widget.trailingExtra!,
          if (canReveal)
            IconButton(
              tooltip: _revealed ? '隐藏' : '显示明文',
              visualDensity: VisualDensity.compact,
              onPressed: () => setState(() => _revealed = !_revealed),
              icon: Icon(
                _revealed
                    ? Icons.visibility_off_outlined
                    : Icons.visibility_outlined,
                size: 19,
              ),
            ),
          IconButton(
            tooltip: '复制${widget.label}',
            visualDensity: VisualDensity.compact,
            onPressed: () => ClipboardHelper.copyText(
              context,
              label: widget.label,
              value: widget.value,
              isSensitive: widget.isSensitive,
              autoClear: widget.autoClearClipboard,
            ),
            icon: const Icon(Icons.copy_rounded, size: 18),
          ),
        ],
      ),
    );
  }
}

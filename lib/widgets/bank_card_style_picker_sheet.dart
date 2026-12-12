import 'dart:convert';
import 'dart:typed_data';

import 'package:file_picker/file_picker.dart';
import 'package:material_ui/material_ui.dart';

import '../core/constants/bank_card_styles.dart';

class BankCardStylePickResult {
  final String cardStyleKey;
  final int? customColorValue;
  final int? customSecondaryColorValue;
  final String? customImageBase64;

  const BankCardStylePickResult({
    required this.cardStyleKey,
    this.customColorValue,
    this.customSecondaryColorValue,
    this.customImageBase64,
  });
}

Future<BankCardStylePickResult?> showBankCardStylePickerSheet(
  BuildContext context, {
  required String currentKey,
  int? currentColorValue,
  int? currentSecondaryColorValue,
  String? currentImageBase64,
}) {
  return showModalBottomSheet<BankCardStylePickResult>(
    context: context,
    isScrollControlled: true,
    showDragHandle: true,
    builder: (ctx) => _BankCardStylePickerSheet(
      currentKey: currentKey,
      currentColorValue: currentColorValue,
      currentSecondaryColorValue: currentSecondaryColorValue,
      currentImageBase64: currentImageBase64,
    ),
  );
}

class _BankCardStylePickerSheet extends StatefulWidget {
  final String currentKey;
  final int? currentColorValue;
  final int? currentSecondaryColorValue;
  final String? currentImageBase64;

  const _BankCardStylePickerSheet({
    required this.currentKey,
    this.currentColorValue,
    this.currentSecondaryColorValue,
    this.currentImageBase64,
  });

  @override
  State<_BankCardStylePickerSheet> createState() =>
      _BankCardStylePickerSheetState();
}

class _BankCardStylePickerSheetState extends State<_BankCardStylePickerSheet> {
  String _selectedGroup = '全部';
  late int _primaryColorVal;
  int? _secondaryColorVal;

  @override
  void initState() {
    super.initState();
    _primaryColorVal =
        widget.currentColorValue ?? BankCardStyles.customColorChoices.first;
    _secondaryColorVal = widget.currentSecondaryColorValue;
  }

  Future<void> _pickCustomImage() async {
    final picked = await FilePicker.pickFile(
      dialogTitle: '选择银行卡自定义卡面图片',
      type: FileType.image,
    );
    if (picked == null || !mounted) return;
    final bytes = await picked.readAsBytes();
    if (bytes.isEmpty || !mounted) return;
    if (bytes.length > 2 * 1024 * 1024) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('卡面图片建议小于 2MB')),
      );
      return;
    }
    Navigator.of(context).pop(
      BankCardStylePickResult(
        cardStyleKey: 'custom_image',
        customColorValue: _primaryColorVal,
        customSecondaryColorValue: _secondaryColorVal,
        customImageBase64: base64Encode(bytes),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final filtered = _selectedGroup == '全部'
        ? BankCardStyles.presets
        : BankCardStyles.presets
            .where((p) => p.bankGroup == _selectedGroup)
            .toList();

    Uint8List? existingImageBytes;
    if (widget.currentImageBase64 != null &&
        widget.currentImageBase64!.isNotEmpty) {
      try {
        existingImageBytes = base64Decode(widget.currentImageBase64!);
      } catch (_) {}
    }

    return SafeArea(
      child: SizedBox(
        height: MediaQuery.of(context).size.height * 0.78,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(18, 0, 18, 10),
              child: Row(
                children: [
                  const Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          '选择银行卡卡面',
                          style: TextStyle(
                            fontSize: 17,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                        SizedBox(height: 2),
                        Text(
                          '内置常见银联及联名卡面，或自定义渐变/上传图片',
                          style: TextStyle(fontSize: 12),
                        ),
                      ],
                    ),
                  ),
                  TextButton(
                    onPressed: () => Navigator.of(context).pop(
                      const BankCardStylePickResult(cardStyleKey: ''),
                    ),
                    child: const Text('自动识别'),
                  ),
                ],
              ),
            ),
            // Bank filter chips
            SizedBox(
              height: 40,
              child: ListView(
                scrollDirection: Axis.horizontal,
                padding: const EdgeInsets.symmetric(horizontal: 16),
                children: [
                  ...BankCardStyles.bankGroups.map((g) {
                    final selected = _selectedGroup == g;
                    return Padding(
                      padding: const EdgeInsets.only(right: 8),
                      child: ChoiceChip(
                        showCheckmark: false,
                        label: Text(g),
                        selected: selected,
                        onSelected: (_) => setState(() => _selectedGroup = g),
                      ),
                    );
                  }),
                  ChoiceChip(
                    showCheckmark: false,
                    avatar: const Icon(Icons.tune_rounded, size: 16),
                    label: const Text('自定义'),
                    selected: _selectedGroup == '自定义',
                    onSelected: (_) => setState(() => _selectedGroup = '自定义'),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 12),
            Expanded(
              child: _selectedGroup == '自定义'
                  ? ListView(
                      padding: const EdgeInsets.fromLTRB(16, 4, 16, 24),
                      children: [
                        Card(
                          child: Padding(
                            padding: const EdgeInsets.all(14),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                const Text(
                                  '自定义双色渐变',
                                  style: TextStyle(
                                    fontWeight: FontWeight.w700,
                                    fontSize: 14,
                                  ),
                                ),
                                const SizedBox(height: 10),
                                const Text(
                                  '主色调',
                                  style: TextStyle(fontSize: 12),
                                ),
                                const SizedBox(height: 6),
                                Wrap(
                                  spacing: 8,
                                  runSpacing: 8,
                                  children: BankCardStyles.customColorChoices
                                      .map((val) {
                                    final selected = _primaryColorVal == val;
                                    return _ColorDot(
                                      color: Color(val),
                                      selected: selected,
                                      onTap: () => setState(
                                        () => _primaryColorVal = val,
                                      ),
                                    );
                                  }).toList(),
                                ),
                                const SizedBox(height: 12),
                                const Text(
                                  '副色调（可选）',
                                  style: TextStyle(fontSize: 12),
                                ),
                                const SizedBox(height: 6),
                                Wrap(
                                  spacing: 8,
                                  runSpacing: 8,
                                  children: BankCardStyles.customColorChoices
                                      .map((val) {
                                    final selected = _secondaryColorVal == val;
                                    return _ColorDot(
                                      color: Color(val),
                                      selected: selected,
                                      onTap: () => setState(
                                        () => _secondaryColorVal = val,
                                      ),
                                    );
                                  }).toList(),
                                ),
                                const SizedBox(height: 14),
                                SizedBox(
                                  width: double.infinity,
                                  child: FilledButton.icon(
                                    onPressed: () => Navigator.of(context).pop(
                                      BankCardStylePickResult(
                                        cardStyleKey: 'custom_color',
                                        customColorValue: _primaryColorVal,
                                        customSecondaryColorValue:
                                            _secondaryColorVal,
                                        customImageBase64:
                                            widget.currentImageBase64,
                                      ),
                                    ),
                                    icon: const Icon(Icons.palette_outlined),
                                    label: const Text('使用此自定义渐变'),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                        const SizedBox(height: 12),
                        Card(
                          child: Padding(
                            padding: const EdgeInsets.all(14),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                const Text(
                                  '上传本地图片作为卡面',
                                  style: TextStyle(
                                    fontWeight: FontWeight.w700,
                                    fontSize: 14,
                                  ),
                                ),
                                const SizedBox(height: 6),
                                Text(
                                  '支持相册或本地图片（建议 < 2MB），自动叠加暗色遮罩保证卡号清晰。',
                                  style: TextStyle(
                                    fontSize: 12,
                                    color: scheme.onSurfaceVariant,
                                  ),
                                ),
                                if (existingImageBytes != null) ...[
                                  const SizedBox(height: 10),
                                  ClipRRect(
                                    borderRadius: BorderRadius.circular(12),
                                    child: SizedBox(
                                      height: 92,
                                      width: double.infinity,
                                      child: Image.memory(
                                        existingImageBytes,
                                        fit: BoxFit.cover,
                                        gaplessPlayback: true,
                                      ),
                                    ),
                                  ),
                                ],
                                const SizedBox(height: 12),
                                SizedBox(
                                  width: double.infinity,
                                  child: OutlinedButton.icon(
                                    onPressed: _pickCustomImage,
                                    icon: const Icon(Icons.image_outlined),
                                    label: const Text('从本地选择卡面图片'),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ],
                    )
                  : GridView.builder(
                      padding: const EdgeInsets.fromLTRB(16, 4, 16, 24),
                      gridDelegate:
                          const SliverGridDelegateWithFixedCrossAxisCount(
                        crossAxisCount: 2,
                        mainAxisSpacing: 12,
                        crossAxisSpacing: 12,
                        childAspectRatio: 1.48,
                      ),
                      itemCount: filtered.length,
                      itemBuilder: (_, index) {
                        final preset = filtered[index];
                        final selected = widget.currentKey == preset.key;
                        return InkWell(
                          borderRadius: BorderRadius.circular(16),
                          onTap: () => Navigator.of(context).pop(
                            BankCardStylePickResult(
                              cardStyleKey: preset.key,
                              customColorValue: widget.currentColorValue,
                              customSecondaryColorValue:
                                  widget.currentSecondaryColorValue,
                              customImageBase64: widget.currentImageBase64,
                            ),
                          ),
                          child: Container(
                            clipBehavior: Clip.antiAlias,
                            decoration: BoxDecoration(
                              borderRadius: BorderRadius.circular(16),
                              gradient: LinearGradient(
                                begin: Alignment.topLeft,
                                end: Alignment.bottomRight,
                                colors: preset.colors,
                              ),
                              border: Border.all(
                                color: selected
                                    ? scheme.primary
                                    : Colors.black.withValues(alpha: 0.12),
                                width: selected ? 2.6 : 1,
                              ),
                            ),
                            child: Stack(
                              children: [
                                Positioned.fill(
                                  child: CustomPaint(
                                    painter: BankCardArtworkPainter(
                                      motif: preset.motif,
                                      accentColor: preset.accentColor,
                                    ),
                                  ),
                                ),
                                Padding(
                                  padding: const EdgeInsets.all(11),
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Row(
                                        children: [
                                          Container(
                                            width: 22,
                                            height: 15,
                                            decoration: BoxDecoration(
                                              borderRadius:
                                                  BorderRadius.circular(3),
                                              gradient: const LinearGradient(
                                                colors: [
                                                  Color(0xFFFDE68A),
                                                  Color(0xFFD97706),
                                                ],
                                              ),
                                            ),
                                          ),
                                          const Spacer(),
                                          if (selected)
                                            Icon(
                                              Icons.check_circle_rounded,
                                              size: 18,
                                              color: preset.textColor,
                                            ),
                                        ],
                                      ),
                                      const Spacer(),
                                      Text(
                                        preset.label,
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                        style: TextStyle(
                                          color: preset.textColor,
                                          fontSize: 12.5,
                                          fontWeight: FontWeight.w700,
                                        ),
                                      ),
                                      Text(
                                        preset.badge,
                                        maxLines: 1,
                                        style: TextStyle(
                                          color: preset.textColor
                                              .withValues(alpha: 0.78),
                                          fontSize: 10.5,
                                        ),
                                      ),
                                    ],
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
        ),
      ),
    );
  }
}

class _ColorDot extends StatelessWidget {
  final Color color;
  final bool selected;
  final VoidCallback onTap;

  const _ColorDot({
    required this.color,
    required this.selected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return InkWell(
      borderRadius: BorderRadius.circular(18),
      onTap: onTap,
      child: Container(
        width: 28,
        height: 28,
        decoration: BoxDecoration(
          color: color,
          shape: BoxShape.circle,
          border: Border.all(
            color: selected
                ? Theme.of(context).colorScheme.onSurface
                : Colors.white.withValues(alpha: 0.7),
            width: selected ? 2.4 : 1.2,
          ),
        ),
        child: selected
            ? const Icon(Icons.check_rounded, size: 16, color: Colors.white)
            : null,
      ),
    );
  }
}

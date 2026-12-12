import 'dart:convert';
import 'dart:typed_data';

import 'package:material_ui/material_ui.dart';

import '../core/constants/bank_card_styles.dart';
import '../core/models/vault_item.dart';
import '../core/storage/vault_storage.dart';
import '../core/utils/card_utils.dart';
import '../core/utils/clipboard_helper.dart';
import 'cartoon_theme_decor.dart';

class BankCardVisual extends StatefulWidget {
  final BankCardDetails card;
  final bool privacyMask;
  final bool autoClearClipboard;
  final ThemePresetPreference? themePreset;

  const BankCardVisual({
    super.key,
    required this.card,
    this.privacyMask = true,
    this.autoClearClipboard = true,
    this.themePreset,
  });

  @override
  State<BankCardVisual> createState() => _BankCardVisualState();
}

class _BankCardVisualState extends State<BankCardVisual> {
  bool _revealed = false;
  Uint8List? _cachedImageBytes;
  String? _cachedImageRaw;

  @override
  void initState() {
    super.initState();
    _syncCachedImage();
  }

  @override
  void didUpdateWidget(covariant BankCardVisual oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.card.customCardImageBase64 != _cachedImageRaw) {
      _syncCachedImage();
    }
  }

  void _syncCachedImage() {
    final raw = widget.card.customCardImageBase64;
    _cachedImageRaw = raw;
    if (raw == null || raw.isEmpty) {
      _cachedImageBytes = null;
      return;
    }
    try {
      _cachedImageBytes = base64Decode(raw);
    } catch (_) {
      _cachedImageBytes = null;
    }
  }

  @override
  Widget build(BuildContext context) {
    final c = widget.card;
    final masked = widget.privacyMask && !_revealed;
    final cardNumberDisplay = c.cardNumber.trim().isEmpty
        ? '未填写卡号'
        : (masked
            ? CardUtils.maskCardNumber(c.cardNumber)
            : CardUtils.formatCardNumber(c.cardNumber));
    final cvvDisplay = c.cvv.isEmpty ? '--' : (masked ? '•••' : c.cvv);
    final detectedNetwork = c.network.isNotEmpty
        ? c.network
        : CardUtils.detectNetwork(c.cardNumber);
    final stylePreset = BankCardStyles.resolve(c);
    final customImageBytes =
        c.cardStyleKey == 'custom_image' ? _cachedImageBytes : null;
    final fgColor = customImageBytes != null ? Colors.white : stylePreset.textColor;

    return Container(
      width: double.infinity,
      clipBehavior: Clip.antiAlias,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(20),
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: stylePreset.colors,
        ),
        boxShadow: [
          BoxShadow(
            color: stylePreset.colors.last.withValues(alpha: 0.24),
            blurRadius: 20,
            offset: const Offset(0, 8),
          ),
        ],
      ),
      child: Stack(
        children: [
          if (customImageBytes != null) ...[
            Positioned.fill(
              child: Image.memory(
                customImageBytes,
                fit: BoxFit.cover,
                gaplessPlayback: true,
              ),
            ),
            Positioned.fill(
              child: DecoratedBox(
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                    colors: [
                      Colors.black.withValues(alpha: 0.30),
                      Colors.black.withValues(alpha: 0.56),
                    ],
                  ),
                ),
              ),
            ),
          ] else
            Positioned.fill(
              child: CustomPaint(
                painter: BankCardArtworkPainter(
                  motif: stylePreset.motif,
                  accentColor: stylePreset.accentColor,
                ),
              ),
            ),
          Padding(
            padding: const EdgeInsets.all(20),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    // Metallic EMV chip
                    Container(
                      width: 34,
                      height: 24,
                      margin: const EdgeInsets.only(right: 10),
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(5),
                        gradient: const LinearGradient(
                          begin: Alignment.topLeft,
                          end: Alignment.bottomRight,
                          colors: [
                            Color(0xFFFDE68A),
                            Color(0xFFD97706),
                          ],
                        ),
                        border: Border.all(
                          color: Colors.white.withValues(alpha: 0.45),
                          width: 0.8,
                        ),
                      ),
                      child: Center(
                        child: Container(
                          width: 20,
                          height: 12,
                          decoration: BoxDecoration(
                            borderRadius: BorderRadius.circular(2),
                            border: Border.all(
                              color: Colors.black.withValues(alpha: 0.22),
                              width: 0.7,
                            ),
                          ),
                        ),
                      ),
                    ),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            c.bankName.isEmpty ? '银行卡' : c.bankName,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              color: fgColor,
                              fontSize: 16.5,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            [c.cardType, c.currency]
                                .where((e) => e.isNotEmpty)
                                .join(' · '),
                            style: TextStyle(
                              color: fgColor.withValues(alpha: 0.72),
                              fontSize: 12,
                            ),
                          ),
                        ],
                      ),
                    ),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 5,
                      ),
                      decoration: BoxDecoration(
                        color: fgColor.withValues(alpha: 0.14),
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: Text(
                        detectedNetwork,
                        style: TextStyle(
                          color: fgColor,
                          fontSize: 12,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 22),
                Row(
                  children: [
                    Expanded(
                      child: GestureDetector(
                        onTap: c.cardNumber.trim().isEmpty
                            ? null
                            : () => ClipboardHelper.copyText(
                                  context,
                                  label: '银行卡号',
                                  value: CardUtils.digitsOnly(c.cardNumber),
                                  isSensitive: true,
                                  autoClear: widget.autoClearClipboard,
                                ),
                        child: Text(
                          cardNumberDisplay,
                          style: TextStyle(
                            color: fgColor,
                            fontSize: 19,
                            fontWeight: FontWeight.w700,
                            letterSpacing: 1.6,
                            fontFamily: 'monospace',
                          ),
                        ),
                      ),
                    ),
                    if (widget.privacyMask)
                      IconButton(
                        tooltip: _revealed ? '隐藏卡号' : '显示卡号',
                        onPressed: () =>
                            setState(() => _revealed = !_revealed),
                        icon: Icon(
                          _revealed
                              ? Icons.visibility_off_outlined
                              : Icons.visibility_outlined,
                          color: fgColor.withValues(alpha: 0.8),
                          size: 20,
                        ),
                      ),
                  ],
                ),
                const SizedBox(height: 18),
                Row(
                  children: [
                    Expanded(
                      flex: 2,
                      child: _CardMeta(
                        label: '持卡人',
                        value: c.cardholderName.isEmpty
                            ? '未填写'
                            : c.cardholderName,
                        fgColor: fgColor,
                      ),
                    ),
                    Expanded(
                      child: _CardMeta(
                        label: '有效期',
                        value: c.expiryDate.isEmpty ? '--/--' : c.expiryDate,
                        fgColor: fgColor,
                      ),
                    ),
                    Expanded(
                      child: GestureDetector(
                        onTap: c.cvv.isEmpty
                            ? null
                            : () => ClipboardHelper.copyText(
                                  context,
                                  label: 'CVV 安全码',
                                  value: c.cvv,
                                  isSensitive: true,
                                  autoClear: widget.autoClearClipboard,
                                ),
                        child: _CardMeta(
                          label: 'CVV',
                          value: cvvDisplay,
                          fgColor: fgColor,
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
          if (widget.themePreset != null && widget.themePreset!.isCartoon)
            Positioned(
              right: 8,
              bottom: 6,
              child: IgnorePointer(
                child: Opacity(
                  opacity: 0.72,
                  child: CartoonCornerDoodle(
                    preset: widget.themePreset!,
                    size: 34,
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}

class _CardMeta extends StatelessWidget {
  final String label;
  final String value;
  final Color fgColor;

  const _CardMeta({
    required this.label,
    required this.value,
    this.fgColor = Colors.white,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: TextStyle(
            color: fgColor.withValues(alpha: 0.62),
            fontSize: 11,
          ),
        ),
        const SizedBox(height: 2),
        Text(
          value,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: TextStyle(
            color: fgColor,
            fontSize: 13.5,
            fontWeight: FontWeight.w600,
          ),
        ),
      ],
    );
  }
}

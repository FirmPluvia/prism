import 'package:material_ui/material_ui.dart';

import '../core/models/vault_item.dart';
import '../core/utils/card_utils.dart';
import '../core/utils/clipboard_helper.dart';

class BankCardVisual extends StatefulWidget {
  final BankCardDetails card;
  final bool privacyMask;
  final bool autoClearClipboard;

  const BankCardVisual({
    super.key,
    required this.card,
    this.privacyMask = true,
    this.autoClearClipboard = true,
  });

  @override
  State<BankCardVisual> createState() => _BankCardVisualState();
}

class _BankCardVisualState extends State<BankCardVisual> {
  bool _revealed = false;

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

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(22),
        gradient: const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            Color(0xFF1F2942),
            Color(0xFF13192B),
            Color(0xFF1E1B3A),
          ],
        ),
        border: Border.all(
          color: const Color(0xFFF59E0B).withValues(alpha: 0.35),
          width: 1.2,
        ),
        boxShadow: [
          BoxShadow(
            color: const Color(0xFF000000).withValues(alpha: 0.28),
            blurRadius: 18,
            offset: const Offset(0, 8),
          ),
        ],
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
                      c.bankName.isEmpty ? '银行卡' : c.bankName,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 16,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      [c.cardType, c.currency]
                          .where((e) => e.isNotEmpty)
                          .join(' · '),
                      style: TextStyle(
                        color: Colors.white.withValues(alpha: 0.72),
                        fontSize: 12,
                      ),
                    ),
                  ],
                ),
              ),
              Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                decoration: BoxDecoration(
                  color: const Color(0xFFF59E0B).withValues(alpha: 0.18),
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(
                    color: const Color(0xFFF59E0B).withValues(alpha: 0.45),
                  ),
                ),
                child: Text(
                  detectedNetwork,
                  style: const TextStyle(
                    color: Color(0xFFFBBF24),
                    fontSize: 12,
                    fontWeight: FontWeight.w700,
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
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 19,
                      fontWeight: FontWeight.w600,
                      fontFamily: 'monospace',
                      letterSpacing: 1.4,
                    ),
                  ),
                ),
              ),
              IconButton(
                tooltip: _revealed ? '遮罩敏感信息' : '显示卡号与 CVV',
                onPressed: () => setState(() => _revealed = !_revealed),
                icon: Icon(
                  _revealed
                      ? Icons.visibility_off_outlined
                      : Icons.visibility_outlined,
                  color: Colors.white70,
                  size: 20,
                ),
              ),
            ],
          ),
          const SizedBox(height: 18),
          Row(
            children: [
              Expanded(
                flex: 3,
                child: _CardMeta(
                  label: '持卡人',
                  value: c.cardholderName.isEmpty ? '-' : c.cardholderName,
                ),
              ),
              Expanded(
                flex: 2,
                child: _CardMeta(
                  label: '有效期',
                  value: c.expiryDate.isEmpty ? '--/--' : c.expiryDate,
                ),
              ),
              Expanded(
                flex: 2,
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
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _CardMeta extends StatelessWidget {
  final String label;
  final String value;

  const _CardMeta({required this.label, required this.value});

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: TextStyle(
            color: Colors.white.withValues(alpha: 0.6),
            fontSize: 11,
          ),
        ),
        const SizedBox(height: 2),
        Text(
          value,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: const TextStyle(
            color: Colors.white,
            fontSize: 13.5,
            fontWeight: FontWeight.w600,
          ),
        ),
      ],
    );
  }
}

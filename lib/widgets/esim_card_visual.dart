import 'package:material_ui/material_ui.dart';

import '../core/constants/app_theme.dart';
import '../core/models/vault_item.dart';
import '../core/storage/vault_storage.dart';
import '../core/utils/clipboard_helper.dart';
import '../core/utils/esim_utils.dart';
import 'cartoon_theme_decor.dart';

class EsimCardVisual extends StatelessWidget {
  final EsimDetails esim;
  final bool privacyMask;
  final bool autoClearClipboard;
  final ThemePresetPreference? themePreset;
  final VoidCallback? onShowQr;
  final VoidCallback? onCheckInKeepAlive;

  const EsimCardVisual({
    super.key,
    required this.esim,
    this.privacyMask = true,
    this.autoClearClipboard = true,
    this.themePreset,
    this.onShowQr,
    this.onCheckInKeepAlive,
  });

  @override
  Widget build(BuildContext context) {
    final status = EsimUtils.evaluateKeepAliveStatus(esim.expiryDate);
    final days = EsimUtils.daysRemaining(esim.expiryDate);

    final Color badgeColor;
    switch (status) {
      case KeepAliveStatus.expired:
        badgeColor = PrismColors.roseAccent;
      case KeepAliveStatus.urgent:
        badgeColor = PrismColors.amberAccent;
      case KeepAliveStatus.upcoming:
        badgeColor = const Color(0xFF0284C7);
      case KeepAliveStatus.healthy:
        badgeColor = PrismColors.emeraldAccent;
      case KeepAliveStatus.none:
        badgeColor = const Color(0xFF64748B);
    }

    String countdownText;
    if (days == null) {
      countdownText = '未设保号期限';
    } else if (days < 0) {
      countdownText = '已逾期 ${-days} 天';
    } else if (days == 0) {
      countdownText = '今天到期';
    } else {
      countdownText = '剩余 $days 天';
    }

    final lpa = esim.lpaString.isNotEmpty
        ? esim.lpaString
        : EsimUtils.buildLpaString(
            smdpAddress: esim.smdpAddress,
            activationCode: esim.activationCode,
            confirmationCode: esim.confirmationCode,
          );

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(20),
        gradient: const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            Color(0xFF0F766E),
            Color(0xFF1E3A8A),
          ],
        ),
        boxShadow: [
          BoxShadow(
            color: const Color(0xFF1E3A8A).withValues(alpha: 0.16),
            blurRadius: 20,
            offset: const Offset(0, 8),
          ),
        ],
      ),
      child: Stack(
        children: [
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.all(9),
                decoration: BoxDecoration(
                  color: Colors.white.withValues(alpha: 0.16),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: const Icon(
                  Icons.sim_card_rounded,
                  color: Colors.white,
                  size: 22,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Flexible(
                          child: Text(
                            esim.provider.isEmpty
                                ? (esim.isPhysicalSim ? '普通 SIM 卡' : '虚拟 eSIM')
                                : esim.provider,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              color: Colors.white,
                              fontSize: 16.5,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ),
                        const SizedBox(width: 6),
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 7,
                            vertical: 2,
                          ),
                          decoration: BoxDecoration(
                            color: Colors.white.withValues(alpha: 0.18),
                            borderRadius: BorderRadius.circular(6),
                          ),
                          child: Text(
                            esim.simType,
                            style: const TextStyle(
                              color: Colors.white,
                              fontSize: 10.5,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 2),
                    Text(
                      [esim.region, esim.status]
                          .where((e) => e.isNotEmpty)
                          .join(' · '),
                      style: TextStyle(
                        color: Colors.white.withValues(alpha: 0.76),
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
                  color: Colors.white.withValues(alpha: 0.94),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Text(
                  countdownText,
                  style: TextStyle(
                    color: badgeColor,
                    fontSize: 12,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 18),
          if (esim.phoneNumber.isNotEmpty)
            GestureDetector(
              onTap: () => ClipboardHelper.copyText(
                context,
                label: 'SIM 号码',
                value: esim.phoneNumber,
                isSensitive: false,
                autoClear: autoClearClipboard,
              ),
              child: Text(
                esim.phoneNumber,
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 20,
                  fontWeight: FontWeight.w700,
                  fontFamily: 'monospace',
                ),
              ),
            ),
          if (esim.planInfo.isNotEmpty) ...[
            const SizedBox(height: 4),
            Text(
              esim.planInfo,
              style: TextStyle(
                color: Colors.white.withValues(alpha: 0.82),
                fontSize: 12.5,
              ),
            ),
          ],
          if (esim.keepAliveRule.isNotEmpty || esim.expiryDate.isNotEmpty) ...[
            const SizedBox(height: 12),
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(
                color: Colors.white.withValues(alpha: 0.12),
                borderRadius: BorderRadius.circular(12),
              ),
              child: Text(
                [
                  if (esim.expiryDate.isNotEmpty) '下次截止：${esim.expiryDate}',
                  if (esim.keepAliveRule.isNotEmpty) '规则：${esim.keepAliveRule}',
                ].join('  |  '),
                style: TextStyle(
                  color: Colors.white.withValues(alpha: 0.92),
                  fontSize: 12,
                ),
              ),
            ),
          ],
          if (lpa.isNotEmpty || onCheckInKeepAlive != null) ...[
            const SizedBox(height: 14),
            Wrap(
              spacing: 10,
              runSpacing: 8,
              children: [
                if (lpa.isNotEmpty && onShowQr != null)
                  FilledButton.icon(
                    onPressed: onShowQr,
                    style: FilledButton.styleFrom(
                      backgroundColor: Colors.white,
                      foregroundColor: const Color(0xFF0F172A),
                    ),
                    icon: const Icon(Icons.qr_code_2_rounded, size: 18),
                    label: const Text('显示 LPA 二维码'),
                  ),
                if (onCheckInKeepAlive != null)
                  OutlinedButton.icon(
                    onPressed: onCheckInKeepAlive,
                    style: OutlinedButton.styleFrom(
                      foregroundColor: Colors.white,
                      side: BorderSide(
                        color: Colors.white.withValues(alpha: 0.55),
                      ),
                    ),
                    icon: const Icon(Icons.check_circle_outline_rounded,
                        size: 18),
                    label: const Text('打卡已保号'),
                  ),
              ],
            ),
          ],
        ],
      ),
          if (themePreset != null && themePreset!.isCartoon)
            Positioned(
              right: 0,
              bottom: 0,
              child: IgnorePointer(
                child: Opacity(
                  opacity: 0.72,
                  child: CartoonCornerDoodle(
                    preset: themePreset!,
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

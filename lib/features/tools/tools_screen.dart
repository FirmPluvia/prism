import 'package:material_ui/material_ui.dart';

import '../../core/constants/app_theme.dart';
import '../../core/crypto/password_generator.dart';
import '../../core/models/vault_item.dart';
import '../../core/state/vault_controller.dart';
import '../../core/utils/card_utils.dart';
import '../../core/utils/esim_utils.dart';
import '../../widgets/asset_avatar.dart';
import '../../widgets/password_generator_sheet.dart';
import '../../widgets/totp_code_card.dart';
import '../vault/asset_detail_screen.dart';
import 'totp_authenticator_screen.dart';

class ToolsScreen extends StatelessWidget {
  final VaultController controller;
  final double topInset;
  final double bottomInset;

  const ToolsScreen({
    super.key,
    required this.controller,
    this.topInset = 0,
    this.bottomInset = 24,
  });

  void _openItem(BuildContext context, VaultItem item) {
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => AssetDetailScreen(
          controller: controller,
          itemId: item.id,
        ),
      ),
    );
  }

  void _openTotpAuthenticator(BuildContext context) {
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => TotpAuthenticatorScreen(controller: controller),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final ctrl = controller;
    final score = ctrl.securityScore;
    final expiringEsims = ctrl.expiringEsims;
    final expiringCards = ctrl.expiringBankCards;
    final expiringKeys = ctrl.expiringDeveloperKeys;
    final weakAudits = ctrl.weakPasswordAudits;
    final reusedGroups = ctrl.reusedPasswordGroups;
    final totpItems = ctrl.totpItems;
    final scheme = Theme.of(context).colorScheme;

    final Color scoreColor;
    final String scoreLabel;
    if (score >= 85) {
      scoreColor = PrismColors.emeraldAccent;
      scoreLabel = '资产状态健康';
    } else if (score >= 60) {
      scoreColor = PrismColors.amberAccent;
      scoreLabel = '建议关注部分隐患';
    } else {
      scoreColor = PrismColors.roseAccent;
      scoreLabel = '存在高优先级到期或弱密码风险';
    }

    return ListView(
      padding: EdgeInsets.fromLTRB(16, topInset + 8, 16, bottomInset + 28),
      children: [
        // Security Score Card
        Card(
          child: Padding(
            padding: const EdgeInsets.all(18),
            child: Row(
              children: [
                SizedBox(
                  width: 68,
                  height: 68,
                  child: Stack(
                    alignment: Alignment.center,
                    children: [
                      CircularProgressIndicator(
                        value: score / 100.0,
                        strokeWidth: 7,
                        color: scoreColor,
                        backgroundColor: scheme.outlineVariant,
                      ),
                      Text(
                        '$score',
                        style: TextStyle(
                          fontSize: 20,
                          fontWeight: FontWeight.w800,
                          color: scoreColor,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 16),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        '保险库安全与保号体检',
                        style: TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        scoreLabel,
                        style: TextStyle(
                          color: scoreColor,
                          fontWeight: FontWeight.w600,
                          fontSize: 13,
                        ),
                      ),
                      const SizedBox(height: 8),
                      Wrap(
                        spacing: 6,
                        runSpacing: 6,
                        children: [
                          _ToolsStatPill(
                            label: '${ctrl.activeItems.length} 项资产',
                            color: PrismColors.indigoAccent,
                          ),
                          _ToolsStatPill(
                            label: '${ctrl.activeLinks.length} 条关联',
                            color: PrismColors.cyanAccent,
                          ),
                          _ToolsStatPill(
                            label: '${totpItems.length} 项 2FA',
                            color: PrismColors.emeraldAccent,
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 12),

        // Quick Entry to 2FA Authenticator Page
        Card(
          child: InkWell(
            borderRadius: BorderRadius.circular(22),
            onTap: () => _openTotpAuthenticator(context),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
              child: Row(
                children: [
                  Container(
                    width: 42,
                    height: 42,
                    decoration: BoxDecoration(
                      color: PrismColors.emeraldAccent.withValues(alpha: 0.14),
                      borderRadius: BorderRadius.circular(13),
                    ),
                    child: const Icon(
                      Icons.security_rounded,
                      color: PrismColors.emeraldAccent,
                      size: 22,
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text(
                          '进入 2FA 动态授权页',
                          style: TextStyle(
                            fontSize: 15,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          totpItems.isEmpty
                              ? '集中查看与搜索所有 TOTP 实时验证码'
                              : '共 ${totpItems.length} 项实时动态令牌，点击一键查看并复制',
                          style: TextStyle(
                            fontSize: 12.5,
                            color: scheme.onSurfaceVariant,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 8),
                  FilledButton.tonal(
                    onPressed: () => _openTotpAuthenticator(context),
                    child: const Text('打开'),
                  ),
                ],
              ),
            ),
          ),
        ),
        const SizedBox(height: 14),

        // Expiring eSIMs, Bank Cards & Developer Keys
        Card(
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Row(
                  children: [
                    Icon(Icons.sim_card_alert_outlined,
                        color: PrismColors.cyanAccent, size: 20),
                    SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        'eSIM 保号、银行卡与开发密钥到期提醒',
                        style:
                            TextStyle(fontWeight: FontWeight.w700, fontSize: 15),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                if (expiringEsims.isEmpty &&
                    expiringCards.isEmpty &&
                    expiringKeys.isEmpty)
                  Text(
                    '未来 30 天内无 eSIM 保号或开发密钥到期，未来 60 天内无银行卡到期。',
                    style: TextStyle(
                      fontSize: 13,
                      color: scheme.onSurfaceVariant,
                    ),
                  )
                else ...[
                  ...expiringEsims.map((esim) {
                    final days =
                        EsimUtils.daysRemaining(esim.esimDetails.expiryDate) ??
                            0;
                    final linkedCount = ctrl.linkCountForItem(esim.id);
                    final urgent = days <= 14;
                    return ListTile(
                      contentPadding: EdgeInsets.zero,
                      leading: CircleAvatar(
                        backgroundColor: (urgent
                                ? PrismColors.roseAccent
                                : PrismColors.amberAccent)
                            .withValues(alpha: 0.16),
                        child: Icon(
                          Icons.sim_card_rounded,
                          color: urgent
                              ? PrismColors.roseAccent
                              : PrismColors.amberAccent,
                        ),
                      ),
                      title: Text(esim.title),
                      subtitle: Text(
                        '${days < 0 ? '已逾期 ${-days} 天' : '剩余 $days 天'} · 影响 $linkedCount 个关联资产',
                      ),
                      trailing: TextButton(
                        onPressed: () async {
                          await ctrl.checkInEsimKeepAlive(esim.id);
                          if (!context.mounted) return;
                          ScaffoldMessenger.of(context).showSnackBar(
                            SnackBar(content: Text('已打卡「${esim.title}」保号')),
                          );
                        },
                        child: const Text('打卡保号'),
                      ),
                      onTap: () => _openItem(context, esim),
                    );
                  }),
                  ...expiringCards.map((card) {
                    final days = CardUtils.daysUntilExpiry(
                          card.bankCardDetails.expiryDate,
                        ) ??
                        0;
                    final linkedCount = ctrl.linkCountForItem(card.id);
                    return ListTile(
                      contentPadding: EdgeInsets.zero,
                      leading: CircleAvatar(
                        backgroundColor:
                            PrismColors.amberAccent.withValues(alpha: 0.16),
                        child: const Icon(
                          Icons.credit_card_rounded,
                          color: PrismColors.amberAccent,
                        ),
                      ),
                      title: Text(card.title),
                      subtitle: Text(
                        '${days < 0 ? '卡片已过期' : '$days 天后到期'} · 关联 $linkedCount 个服务',
                      ),
                      onTap: () => _openItem(context, card),
                    );
                  }),
                  ...expiringKeys.map((devKey) {
                    final d = devKey.developerKeyDetails;
                    final days = EsimUtils.daysRemaining(d.expiresAt) ?? 0;
                    final linkedCount = ctrl.linkCountForItem(devKey.id);
                    final urgent = days <= 14;
                    final badgeColor = urgent
                        ? PrismColors.roseAccent
                        : PrismColors.amberAccent;
                    return ListTile(
                      contentPadding: EdgeInsets.zero,
                      leading: CircleAvatar(
                        backgroundColor: badgeColor.withValues(alpha: 0.16),
                        child: Icon(
                          Icons.terminal_rounded,
                          color: badgeColor,
                        ),
                      ),
                      title: Text(devKey.title),
                      subtitle: Text(
                        '${days < 0 ? '密钥已过期 ${-days} 天' : '$days 天后到期'} · ${d.keyType} · 影响 $linkedCount 个关联资产',
                      ),
                      trailing: const Icon(Icons.chevron_right_rounded),
                      onTap: () => _openItem(context, devKey),
                    );
                  }),
                ],
              ],
            ),
          ),
        ),
        const SizedBox(height: 14),

        // Password Health Audit
        Card(
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Row(
                  children: [
                    Icon(Icons.password_rounded,
                        color: PrismColors.amberAccent, size: 20),
                    SizedBox(width: 8),
                    Text(
                      '弱密码与重复密码检测',
                      style:
                          TextStyle(fontWeight: FontWeight.w700, fontSize: 15),
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                if (weakAudits.isEmpty && reusedGroups.isEmpty)
                  Text(
                    '未发现弱密码或跨账号重复密码，干得漂亮！',
                    style: TextStyle(
                      fontSize: 13,
                      color: scheme.onSurfaceVariant,
                    ),
                  )
                else ...[
                  if (weakAudits.isNotEmpty) ...[
                    Text(
                      '较弱 / 一般密码 (${weakAudits.length})',
                      style: const TextStyle(
                        fontWeight: FontWeight.w600,
                        fontSize: 13,
                        color: PrismColors.amberAccent,
                      ),
                    ),
                    ...weakAudits.map((entry) {
                      final item = entry.item;
                      final analysis = entry.analysis;
                      final badgeColor =
                          analysis.strength == PasswordStrength.weak
                              ? PrismColors.roseAccent
                              : PrismColors.amberAccent;
                      final detail = analysis.findings.isNotEmpty
                          ? analysis.findings.join(' · ')
                          : analysis.hint;
                      return ListTile(
                        dense: true,
                        contentPadding: EdgeInsets.zero,
                        leading:
                            AssetAvatar(item: item, size: 36, borderRadius: 10),
                        title: Row(
                          children: [
                            Expanded(
                              child: Text(
                                item.title,
                                overflow: TextOverflow.ellipsis,
                              ),
                            ),
                            const SizedBox(width: 6),
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 7,
                                vertical: 2,
                              ),
                              decoration: BoxDecoration(
                                color: badgeColor.withValues(alpha: 0.14),
                                borderRadius: BorderRadius.circular(999),
                              ),
                              child: Text(
                                analysis.strength.label,
                                style: TextStyle(
                                  fontSize: 10.5,
                                  fontWeight: FontWeight.w700,
                                  color: badgeColor,
                                ),
                              ),
                            ),
                          ],
                        ),
                        subtitle: Text(
                          detail,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                        ),
                        trailing: const Icon(Icons.chevron_right_rounded),
                        onTap: () => _openItem(context, item),
                      );
                    }),
                  ],
                  if (reusedGroups.isNotEmpty) ...[
                    const SizedBox(height: 6),
                    Text(
                      '存在 ${reusedGroups.length} 组多账号共用同一密码',
                      style: const TextStyle(
                        fontWeight: FontWeight.w600,
                        fontSize: 13,
                        color: PrismColors.roseAccent,
                      ),
                    ),
                    ...reusedGroups.values.map(
                      (group) => Padding(
                        padding: const EdgeInsets.only(top: 6),
                        child: Container(
                          width: double.infinity,
                          padding: const EdgeInsets.all(10),
                          decoration: BoxDecoration(
                            color: PrismColors.roseAccent.withValues(alpha: 0.09),
                            borderRadius: BorderRadius.circular(10),
                          ),
                          child: Wrap(
                            spacing: 6,
                            runSpacing: 6,
                            children: group
                                .map((item) => ActionChip(
                                      label: Text(item.title),
                                      onPressed: () => _openItem(context, item),
                                    ))
                                .toList(),
                          ),
                        ),
                      ),
                    ),
                  ],
                ],
              ],
            ),
          ),
        ),
        const SizedBox(height: 14),

        // 2FA Authenticator Hub
        Card(
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    const Icon(Icons.security_rounded,
                        color: PrismColors.emeraldAccent, size: 20),
                    const SizedBox(width: 8),
                    const Expanded(
                      child: Text(
                        '2FA 动态验证码总览',
                        style: TextStyle(
                            fontWeight: FontWeight.w700, fontSize: 15),
                      ),
                    ),
                    TextButton(
                      onPressed: () => _openTotpAuthenticator(context),
                      child: const Text('授权页'),
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                if (totpItems.isEmpty)
                  Text(
                    '尚无配置 TOTP 密钥的账号或应用。在编辑账号时填入 TOTP 密钥即可在此实时生成验证码。',
                    style: TextStyle(
                      fontSize: 13,
                      color: scheme.onSurfaceVariant,
                    ),
                  )
                else
                  ...totpItems.map(
                    (item) => Padding(
                      padding: const EdgeInsets.only(bottom: 10),
                      child: TotpCodeCard(
                        secretOrUri: item.totpSecret!,
                        title: item.title,
                        privacyMask: ctrl.privacyMaskEnabled,
                        autoClearClipboard: ctrl.prefs.autoClearClipboard,
                      ),
                    ),
                  ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 14),

        // Embedded Password Generator
        const Card(
          child: Padding(
            padding: EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Icon(Icons.auto_fix_high_rounded,
                        color: PrismColors.indigoAccent, size: 20),
                    SizedBox(width: 8),
                    Text(
                      '强密码生成器',
                      style:
                          TextStyle(fontWeight: FontWeight.w700, fontSize: 15),
                    ),
                  ],
                ),
                SizedBox(height: 12),
                PasswordGeneratorPanel(),
              ],
            ),
          ),
        ),
      ],
    );
  }
}

class _ToolsStatPill extends StatelessWidget {
  final String label;
  final Color color;

  const _ToolsStatPill({
    required this.label,
    required this.color,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 3),
      decoration: ShapeDecoration(
        color: color.withValues(alpha: 0.12),
        shape: RoundedSuperellipseBorder(
          borderRadius: BorderRadius.circular(8),
        ),
      ),
      child: Text(
        label,
        style: TextStyle(
          fontSize: 11,
          fontWeight: FontWeight.w600,
          color: color,
        ),
      ),
    );
  }
}

import 'package:material_ui/material_ui.dart';

import '../../core/constants/app_theme.dart';
import '../../core/models/asset_category.dart';
import '../../core/models/vault_item.dart';
import '../../core/state/vault_controller.dart';
import '../../core/utils/card_utils.dart';
import '../../core/utils/esim_utils.dart';
import '../../widgets/asset_avatar.dart';
import '../../widgets/attachment_gallery.dart';
import '../../widgets/bank_card_visual.dart';
import '../../widgets/cartoon_theme_decor.dart';
import '../../widgets/esim_card_visual.dart';
import '../../widgets/prism_glass_surface.dart';
import '../../widgets/qr_code_view.dart';
import '../../widgets/secret_field_tile.dart';
import '../../widgets/totp_code_card.dart';
import 'asset_editor_screen.dart';
import 'link_picker_dialog.dart';

class AssetDetailScreen extends StatefulWidget {
  final VaultController controller;
  final String itemId;
  final ValueChanged<String>? onOpenGraphForItem;

  const AssetDetailScreen({
    super.key,
    required this.controller,
    required this.itemId,
    this.onOpenGraphForItem,
  });

  @override
  State<AssetDetailScreen> createState() => _AssetDetailScreenState();
}

class _AssetDetailScreenState extends State<AssetDetailScreen> {
  Future<void> _addLink(VaultItem item) async {
    final result = await showLinkPickerDialog(
      context,
      controller: widget.controller,
      sourceItemId: item.id,
      sourceTitle: item.title,
    );
    if (result == null) return;
    await widget.controller.addLink(
      sourceId: item.id,
      targetId: result.targetItem.id,
      relationType: result.relationType,
      customLabel: result.customLabel,
      note: result.note,
    );
  }

  Future<void> _confirmDelete(VaultItem item) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('确认删除资产？'),
        content: Text('将删除「${item.title}」及其相关的关联连线，此操作同步后也会在多端生效。'),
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
            child: const Text('删除'),
          ),
        ],
      ),
    );
    if (confirmed != true || !mounted) return;
    await widget.controller.deleteItem(item.id);
    if (mounted) Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: widget.controller,
      builder: (context, _) {
        final ctrl = widget.controller;
        final item = ctrl.itemById(widget.itemId);

        if (item == null) {
          return Scaffold(
            appBar: AppBar(title: const Text('资产详情')),
            body: const Center(child: Text('该资产已被删除或不存在')),
          );
        }

        final mask = ctrl.privacyMaskEnabled;
        final autoClear = ctrl.prefs.autoClearClipboard;
        final links = ctrl.linksForItem(item.id);
        final scheme = Theme.of(context).colorScheme;

        return Scaffold(
          appBar: AppBar(
            toolbarHeight: 62,
            leadingWidth: 44,
            titleSpacing: 4,
            title: Text(
              item.title,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.w700,
                letterSpacing: -0.3,
              ),
            ),
            actions: [
              Padding(
                padding: const EdgeInsets.only(top: 6, bottom: 6, right: 12),
                child: PrismGlassSurface(
                  variant: PrismGlassVariant.regular,
                  elevated: false,
                  child: Material(
                    type: MaterialType.transparency,
                    child: SizedBox(
                      height: 38,
                      child: Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 4),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            IconButton(
                              tooltip: item.isFavorite ? '取消收藏' : '收藏',
                              visualDensity: VisualDensity.compact,
                              constraints: const BoxConstraints(
                                minWidth: 34,
                                minHeight: 34,
                              ),
                              padding: EdgeInsets.zero,
                              onPressed: () => ctrl.toggleFavorite(item.id),
                              icon: Icon(
                                item.isFavorite
                                    ? Icons.star_rounded
                                    : Icons.star_border_rounded,
                                size: 19,
                                color: item.isFavorite
                                    ? PrismColors.amberAccent
                                    : null,
                              ),
                            ),
                            IconButton(
                              tooltip: '编辑',
                              visualDensity: VisualDensity.compact,
                              constraints: const BoxConstraints(
                                minWidth: 34,
                                minHeight: 34,
                              ),
                              padding: EdgeInsets.zero,
                              onPressed: () => Navigator.of(context).push(
                                MaterialPageRoute(
                                  builder: (_) => AssetEditorScreen(
                                    controller: ctrl,
                                    editingItem: item,
                                  ),
                                ),
                              ),
                              icon: const Icon(Icons.edit_outlined, size: 19),
                            ),
                            PopupMenuButton<String>(
                              tooltip: '更多操作',
                              icon: const Icon(Icons.more_horiz_rounded, size: 19),
                              constraints: const BoxConstraints(
                                minWidth: 34,
                                minHeight: 34,
                              ),
                              padding: EdgeInsets.zero,
                              onSelected: (action) {
                                if (action == 'graph' &&
                                    widget.onOpenGraphForItem != null) {
                                  Navigator.of(context).pop();
                                  widget.onOpenGraphForItem!(item.id);
                                } else if (action == 'clone') {
                                  Navigator.of(context).push(
                                    MaterialPageRoute(
                                      builder: (_) => AssetEditorScreen(
                                        controller: ctrl,
                                        cloneFromItem: item,
                                      ),
                                    ),
                                  );
                                } else if (action == 'delete') {
                                  _confirmDelete(item);
                                }
                              },
                              itemBuilder: (_) => [
                                if (widget.onOpenGraphForItem != null)
                                  const PopupMenuItem<String>(
                                    value: 'graph',
                                    child: Row(
                                      children: [
                                        Icon(Icons.hub_outlined, size: 19),
                                        SizedBox(width: 10),
                                        Text('在图谱中查看'),
                                      ],
                                    ),
                                  ),
                                const PopupMenuItem<String>(
                                  value: 'clone',
                                  child: Row(
                                    children: [
                                      Icon(Icons.copy_all_rounded, size: 19),
                                      SizedBox(width: 10),
                                      Text('克隆为新资产'),
                                    ],
                                  ),
                                ),
                                PopupMenuItem<String>(
                                  value: 'delete',
                                  child: Row(
                                    children: [
                                      Icon(
                                        Icons.delete_outline_rounded,
                                        size: 19,
                                        color: scheme.error,
                                      ),
                                      const SizedBox(width: 10),
                                      Text(
                                        '删除资产',
                                        style: TextStyle(color: scheme.error),
                                      ),
                                    ],
                                  ),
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
          body: ListView(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 32),
            children: [
              if (ctrl.prefs.themePreset.isCartoon) ...[
                Row(
                  children: [
                    CartoonStickerPill(preset: ctrl.prefs.themePreset),
                    const Spacer(),
                    CartoonCornerDoodle(
                      preset: ctrl.prefs.themePreset,
                      size: 28,
                    ),
                  ],
                ),
                const SizedBox(height: 10),
              ],
              // Hero Visual Section
              if (item.category == AssetCategory.bankCard) ...[
                BankCardVisual(
                  card: item.bankCardDetails,
                  privacyMask: mask,
                  autoClearClipboard: autoClear,
                  themePreset: ctrl.prefs.themePreset,
                ),
                const SizedBox(height: 14),
              ],
              if (item.category == AssetCategory.esim) ...[
                Builder(builder: (_) {
                  final esim = item.esimDetails;
                  final lpa = esim.lpaString.isNotEmpty
                      ? esim.lpaString
                      : EsimUtils.buildLpaString(
                          smdpAddress: esim.smdpAddress,
                          activationCode: esim.activationCode,
                          confirmationCode: esim.confirmationCode,
                        );
                  return EsimCardVisual(
                    esim: esim,
                    privacyMask: mask,
                    autoClearClipboard: autoClear,
                    themePreset: ctrl.prefs.themePreset,
                    onShowQr: lpa.isEmpty
                        ? null
                        : () => showEsimLpaQrDialog(
                              context,
                              title: item.title,
                              lpaString: lpa,
                            ),
                    onCheckInKeepAlive: () async {
                      await ctrl.checkInEsimKeepAlive(item.id);
                      if (!context.mounted) return;
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(content: Text('已记录本次保号打卡并顺延有效期')),
                      );
                    },
                  );
                }),
                const SizedBox(height: 14),
              ],
              if (item.totpSecret != null) ...[
                TotpCodeCard(
                  secretOrUri: item.totpSecret!,
                  privacyMask: mask,
                  autoClearClipboard: autoClear,
                ),
                const SizedBox(height: 14),
              ],

              // Core Fields Card
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          AssetAvatar(item: item, size: 32, borderRadius: 9),
                          const SizedBox(width: 10),
                          Expanded(
                            child: Text(
                              '${item.category.label}详情',
                              style: const TextStyle(
                                fontWeight: FontWeight.w700,
                                fontSize: 15,
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 10),
                      ..._buildCategoryDetailTiles(
                        item,
                        mask: mask,
                        autoClear: autoClear,
                      ),
                      if (item.customFields.isNotEmpty) ...[
                        const Divider(height: 24),
                        Text(
                          '自定义字段',
                          style: TextStyle(
                            fontSize: 12.5,
                            fontWeight: FontWeight.w700,
                            color: scheme.onSurfaceVariant,
                          ),
                        ),
                        const SizedBox(height: 4),
                        ...item.customFields.map(
                          (cf) => SecretFieldTile(
                            label: cf.label,
                            value: cf.value,
                            isSensitive: cf.isSensitive,
                            globalMask: mask && cf.isSensitive,
                            autoClearClipboard: autoClear,
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
              ),

              if (item.tags.isNotEmpty || item.notes.trim().isNotEmpty) ...[
                const SizedBox(height: 14),
                Card(
                  child: Padding(
                    padding: const EdgeInsets.all(16),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        if (item.tags.isNotEmpty) ...[
                          Wrap(
                            spacing: 6,
                            runSpacing: 6,
                            children: item.tags
                                .map((t) => Chip(label: Text('#$t')))
                                .toList(),
                          ),
                          if (item.notes.trim().isNotEmpty)
                            const SizedBox(height: 12),
                        ],
                        if (item.notes.trim().isNotEmpty) ...[
                          Text(
                            '备注',
                            style: TextStyle(
                              fontSize: 12,
                              color: scheme.onSurfaceVariant,
                            ),
                          ),
                          const SizedBox(height: 4),
                          SelectableText(
                            item.notes,
                            style: const TextStyle(fontSize: 14, height: 1.5),
                          ),
                        ],
                      ],
                    ),
                  ),
                ),
              ],

              if (item.attachments.isNotEmpty) ...[
                const SizedBox(height: 14),
                Card(
                  child: Padding(
                    padding: const EdgeInsets.all(16),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Container(
                              width: 32,
                              height: 32,
                              decoration: BoxDecoration(
                                color: scheme.primary.withValues(alpha: 0.12),
                                borderRadius: BorderRadius.circular(10),
                              ),
                              child: Icon(
                                Icons.photo_library_outlined,
                                color: scheme.primary,
                                size: 18,
                              ),
                            ),
                            const SizedBox(width: 10),
                            Expanded(
                              child: Text(
                                '加密图片附件 (${item.attachments.length})',
                                style: const TextStyle(
                                  fontWeight: FontWeight.w700,
                                  fontSize: 15,
                                ),
                              ),
                            ),
                            if (mask)
                              Text(
                                '关闭隐私遮罩可查看',
                                style: TextStyle(
                                  fontSize: 11.5,
                                  color: scheme.onSurfaceVariant,
                                ),
                              ),
                          ],
                        ),
                        const SizedBox(height: 12),
                        Wrap(
                          spacing: 10,
                          runSpacing: 10,
                          children: item.attachments
                              .map(
                                (att) => EncryptedAttachmentThumb(
                                  controller: ctrl,
                                  attachment: att,
                                  masked: mask,
                                ),
                              )
                              .toList(),
                        ),
                      ],
                    ),
                  ),
                ),
              ],

              const SizedBox(height: 14),

              // Linked Assets Card
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Container(
                            width: 34,
                            height: 34,
                            decoration: BoxDecoration(
                              color: scheme.primary.withValues(alpha: 0.12),
                              borderRadius: BorderRadius.circular(10),
                            ),
                            child: Icon(
                              Icons.hub_outlined,
                              color: scheme.primary,
                              size: 19,
                            ),
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  '关联资产 (${links.length})',
                                  style: const TextStyle(
                                    fontWeight: FontWeight.w700,
                                    fontSize: 15,
                                  ),
                                ),
                                Text(
                                  '点击任意关联项可跳转详情或分析影响',
                                  style: TextStyle(
                                    fontSize: 11.5,
                                    color: scheme.onSurfaceVariant,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          FilledButton.tonalIcon(
                            onPressed: () => _addLink(item),
                            icon: const Icon(Icons.add_link_rounded, size: 18),
                            label: const Text('添加'),
                          ),
                        ],
                      ),
                      const SizedBox(height: 12),
                      if (links.isEmpty)
                        Container(
                          width: double.infinity,
                          padding: const EdgeInsets.all(14),
                          decoration: BoxDecoration(
                            color: scheme.surfaceContainerHighest
                                .withValues(alpha: 0.35),
                            borderRadius: BorderRadius.circular(14),
                            border: Border.all(
                              color: scheme.outline.withValues(alpha: 0.6),
                            ),
                          ),
                          child: Text(
                            '暂无关联记录。你可以把它与手机 eSIM、扣费银行卡、恢复邮箱或相关开发密钥绑定起来。',
                            style: TextStyle(
                              color: scheme.onSurfaceVariant,
                              fontSize: 13,
                              height: 1.45,
                            ),
                          ),
                        )
                      else
                        ...links.map((resolved) {
                          final other = resolved.otherItem;
                          final accent = other.category.accentColor;
                          return Container(
                            margin: const EdgeInsets.only(bottom: 10),
                            decoration: ShapeDecoration(
                              color: scheme.surface,
                              shape: RoundedSuperellipseBorder(
                                borderRadius: BorderRadius.circular(16),
                                side: BorderSide(
                                  color: scheme.outline.withValues(alpha: 0.85),
                                ),
                              ),
                            ),
                            child: InkWell(
                              borderRadius: BorderRadius.circular(16),
                              onTap: () => Navigator.of(context).push(
                                MaterialPageRoute(
                                  builder: (_) => AssetDetailScreen(
                                    controller: ctrl,
                                    itemId: other.id,
                                    onOpenGraphForItem:
                                        widget.onOpenGraphForItem,
                                  ),
                                ),
                              ),
                              child: Padding(
                                padding:
                                    const EdgeInsets.fromLTRB(12, 10, 6, 10),
                                child: Row(
                                  children: [
                                    AssetAvatar(
                                      item: other,
                                      size: 42,
                                      borderRadius: 12,
                                    ),
                                    const SizedBox(width: 12),
                                    Expanded(
                                      child: Column(
                                        crossAxisAlignment:
                                            CrossAxisAlignment.start,
                                        children: [
                                          Row(
                                            children: [
                                              Expanded(
                                                child: Text(
                                                  other.title,
                                                  maxLines: 1,
                                                  overflow:
                                                      TextOverflow.ellipsis,
                                                  style: const TextStyle(
                                                    fontWeight: FontWeight.w700,
                                                    fontSize: 14.5,
                                                  ),
                                                ),
                                              ),
                                              const SizedBox(width: 6),
                                              Container(
                                                padding:
                                                    const EdgeInsets.symmetric(
                                                  horizontal: 7,
                                                  vertical: 2,
                                                ),
                                                decoration: BoxDecoration(
                                                  color: accent.withValues(
                                                      alpha: 0.12),
                                                  borderRadius:
                                                      BorderRadius.circular(
                                                          999),
                                                ),
                                                child: Text(
                                                  other.category.shortLabel,
                                                  style: TextStyle(
                                                    fontSize: 10.5,
                                                    fontWeight: FontWeight.w700,
                                                    color: accent,
                                                  ),
                                                ),
                                              ),
                                            ],
                                          ),
                                          const SizedBox(height: 5),
                                          Wrap(
                                            spacing: 6,
                                            runSpacing: 4,
                                            crossAxisAlignment:
                                                WrapCrossAlignment.center,
                                            children: [
                                              Container(
                                                padding:
                                                    const EdgeInsets.symmetric(
                                                  horizontal: 8,
                                                  vertical: 2.5,
                                                ),
                                                decoration: BoxDecoration(
                                                  color: scheme.primary
                                                      .withValues(alpha: 0.10),
                                                  borderRadius:
                                                      BorderRadius.circular(8),
                                                ),
                                                child: Text(
                                                  '${resolved.isOutgoing ? '→' : '←'} ${resolved.relationLabel}',
                                                  style: TextStyle(
                                                    color: scheme.primary,
                                                    fontSize: 11.5,
                                                    fontWeight: FontWeight.w600,
                                                  ),
                                                ),
                                              ),
                                              if (resolved.link.note.isNotEmpty)
                                                Text(
                                                  resolved.link.note,
                                                  maxLines: 1,
                                                  overflow:
                                                      TextOverflow.ellipsis,
                                                  style: TextStyle(
                                                    fontSize: 12,
                                                    color:
                                                        scheme.onSurfaceVariant,
                                                  ),
                                                ),
                                            ],
                                          ),
                                        ],
                                      ),
                                    ),
                                    IconButton(
                                      tooltip: '解除关联',
                                      visualDensity: VisualDensity.compact,
                                      onPressed: () =>
                                          ctrl.deleteLink(resolved.link.id),
                                      icon: Icon(
                                        Icons.link_off_rounded,
                                        size: 19,
                                        color: scheme.onSurfaceVariant,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ),
                          );
                        }),
                    ],
                  ),
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  List<Widget> _buildCategoryDetailTiles(
    VaultItem item, {
    required bool mask,
    required bool autoClear,
  }) {
    switch (item.category) {
      case AssetCategory.account:
        final d = item.accountDetails;
        return [
          SecretFieldTile(
            label: '用户名',
            value: d.username,
            leadingIcon: Icons.person_outline_rounded,
            autoClearClipboard: autoClear,
          ),
          SecretFieldTile(
            label: '绑定邮箱',
            value: d.email,
            leadingIcon: Icons.email_outlined,
            autoClearClipboard: autoClear,
          ),
          SecretFieldTile(
            label: '绑定手机号',
            value: d.phone,
            leadingIcon: Icons.phone_outlined,
            autoClearClipboard: autoClear,
          ),
          SecretFieldTile(
            label: '密码',
            value: d.password,
            isSensitive: true,
            globalMask: mask,
            monospace: true,
            leadingIcon: Icons.password_rounded,
            autoClearClipboard: autoClear,
          ),
          SecretFieldTile(
            label: '登录方式',
            value: d.loginMethod,
            leadingIcon: Icons.login_rounded,
            autoClearClipboard: autoClear,
          ),
          SecretFieldTile(
            label: '网址 / 入口',
            value: d.website,
            leadingIcon: Icons.language_rounded,
            autoClearClipboard: autoClear,
          ),
          SecretFieldTile(
            label: 'TOTP 密钥',
            value: d.totpSecret,
            isSensitive: true,
            globalMask: mask,
            monospace: true,
            leadingIcon: Icons.security_rounded,
            autoClearClipboard: autoClear,
          ),
          SecretFieldTile(
            label: '恢复备用码',
            value: d.recoveryCodes,
            isSensitive: true,
            globalMask: mask,
            monospace: true,
            leadingIcon: Icons.restore_page_outlined,
            autoClearClipboard: autoClear,
          ),
          SecretFieldTile(
            label: '应用 / 服务名称',
            value: d.appName,
            leadingIcon: Icons.apps_rounded,
            autoClearClipboard: autoClear,
          ),
          SecretFieldTile(
            label: '区域 / 区服',
            value: d.region,
            leadingIcon: Icons.public_rounded,
            autoClearClipboard: autoClear,
          ),
          SecretFieldTile(
            label: '第三方授权登录方式',
            value: d.oauthProvider,
            leadingIcon: Icons.verified_user_outlined,
            autoClearClipboard: autoClear,
          ),
          SecretFieldTile(
            label: '会员方案 / 续费周期',
            value: [d.subscriptionInfo, d.renewalDate]
                .where((e) => e.isNotEmpty)
                .join(' · '),
            leadingIcon: Icons.workspace_premium_outlined,
            autoClearClipboard: autoClear,
          ),
          SecretFieldTile(
            label: '登录设备备注',
            value: d.deviceNote,
            leadingIcon: Icons.devices_outlined,
            autoClearClipboard: autoClear,
          ),
        ];

      case AssetCategory.bankCard:
        final d = item.bankCardDetails;
        return [
          SecretFieldTile(
            label: '发卡机构 / 银行',
            value: d.bankName,
            autoClearClipboard: autoClear,
          ),
          SecretFieldTile(
            label: '卡号',
            value: CardUtils.formatCardNumber(d.cardNumber),
            isSensitive: true,
            globalMask: mask,
            monospace: true,
            autoClearClipboard: autoClear,
          ),
          SecretFieldTile(
            label: '持卡人姓名',
            value: d.cardholderName,
            autoClearClipboard: autoClear,
          ),
          SecretFieldTile(
            label: '有效期',
            value: d.expiryDate,
            autoClearClipboard: autoClear,
          ),
          SecretFieldTile(
            label: 'CVV 安全码',
            value: d.cvv,
            isSensitive: true,
            globalMask: mask,
            monospace: true,
            autoClearClipboard: autoClear,
          ),
          SecretFieldTile(
            label: 'PIN 密码',
            value: d.pin,
            isSensitive: true,
            globalMask: mask,
            monospace: true,
            autoClearClipboard: autoClear,
          ),
          SecretFieldTile(
            label: '卡类型 / 组织 / 币种',
            value: [d.cardType, d.network, d.currency]
                .where((e) => e.isNotEmpty)
                .join(' · '),
            autoClearClipboard: autoClear,
          ),
          SecretFieldTile(
            label: '账单地址',
            value: d.billingAddress,
            autoClearClipboard: autoClear,
          ),
          SecretFieldTile(
            label: '账单日 / 还款日',
            value: [
              if (d.statementDay.isNotEmpty) '账单 ${d.statementDay}',
              if (d.dueDay.isNotEmpty) '还款 ${d.dueDay}',
            ].join('  ·  '),
            autoClearClipboard: autoClear,
          ),
          SecretFieldTile(
            label: '预留手机号',
            value: d.boundPhone,
            autoClearClipboard: autoClear,
          ),
        ];

      case AssetCategory.esim:
        final d = item.esimDetails;
        final lpa = d.lpaString.isNotEmpty
            ? d.lpaString
            : EsimUtils.buildLpaString(
                smdpAddress: d.smdpAddress,
                activationCode: d.activationCode,
                confirmationCode: d.confirmationCode,
              );
        return [
          SecretFieldTile(
            label: '卡类型',
            value: d.simType,
            autoClearClipboard: autoClear,
          ),
          SecretFieldTile(
            label: '运营商',
            value: d.provider,
            autoClearClipboard: autoClear,
          ),
          SecretFieldTile(
            label: '手机号码',
            value: d.phoneNumber,
            monospace: true,
            autoClearClipboard: autoClear,
          ),
          SecretFieldTile(
            label: '归属国家 / 地区',
            value: d.region,
            autoClearClipboard: autoClear,
          ),
          SecretFieldTile(
            label: 'ICCID',
            value: d.iccid,
            isSensitive: true,
            globalMask: mask,
            monospace: true,
            autoClearClipboard: autoClear,
          ),
          if (!d.isPhysicalSim || d.eid.isNotEmpty)
            SecretFieldTile(
              label: 'EID',
              value: d.eid,
              isSensitive: true,
              globalMask: mask,
              monospace: true,
              autoClearClipboard: autoClear,
            ),
          if (!d.isPhysicalSim || d.smdpAddress.isNotEmpty)
            SecretFieldTile(
              label: 'SM-DP+ 地址',
              value: d.smdpAddress,
              monospace: true,
              autoClearClipboard: autoClear,
            ),
          if (!d.isPhysicalSim || d.activationCode.isNotEmpty)
            SecretFieldTile(
              label: '激活码 (Activation Code)',
              value: d.activationCode,
              isSensitive: true,
              globalMask: mask,
              monospace: true,
              autoClearClipboard: autoClear,
            ),
          if (!d.isPhysicalSim || d.confirmationCode.isNotEmpty)
            SecretFieldTile(
              label: '确认码 (Confirmation Code)',
              value: d.confirmationCode,
              isSensitive: true,
              globalMask: mask,
              monospace: true,
              autoClearClipboard: autoClear,
            ),
          if (!d.isPhysicalSim || lpa.isNotEmpty)
            SecretFieldTile(
              label: 'LPA 完整激活串',
              value: lpa,
              isSensitive: true,
              globalMask: mask,
              monospace: true,
              autoClearClipboard: autoClear,
            ),
          SecretFieldTile(
            label: 'PIN 码',
            value: d.pin,
            isSensitive: true,
            globalMask: mask,
            monospace: true,
            autoClearClipboard: autoClear,
          ),
          SecretFieldTile(
            label: 'PUK 码',
            value: d.puk,
            isSensitive: true,
            globalMask: mask,
            monospace: true,
            autoClearClipboard: autoClear,
          ),
          SecretFieldTile(
            label: '套餐信息',
            value: d.planInfo,
            autoClearClipboard: autoClear,
          ),
          SecretFieldTile(
            label: '保号规则',
            value: d.keepAliveRule,
            autoClearClipboard: autoClear,
          ),
          SecretFieldTile(
            label: '上次保号 / 下次截止',
            value: [
              if (d.lastKeepAliveDate.isNotEmpty) '上次 ${d.lastKeepAliveDate}',
              if (d.expiryDate.isNotEmpty) '截止 ${d.expiryDate}',
            ].join('  ·  '),
            autoClearClipboard: autoClear,
          ),
        ];

      case AssetCategory.developerKey:
        final d = item.developerKeyDetails;
        return [
          SecretFieldTile(
            label: '密钥类型',
            value: d.keyType,
            autoClearClipboard: autoClear,
          ),
          SecretFieldTile(
            label: '平台 / 服务商',
            value: d.provider,
            autoClearClipboard: autoClear,
          ),
          SecretFieldTile(
            label: '运行环境',
            value: d.environment,
            autoClearClipboard: autoClear,
          ),
          SecretFieldTile(
            label: 'Endpoint / Host / DSN',
            value: d.endpoint,
            monospace: true,
            autoClearClipboard: autoClear,
          ),
          SecretFieldTile(
            label: 'Access Key ID / 指纹',
            value: d.accessKeyId,
            monospace: true,
            autoClearClipboard: autoClear,
          ),
          SecretFieldTile(
            label: 'Secret / 私钥 / Token',
            value: d.secretKey,
            isSensitive: true,
            globalMask: mask,
            monospace: true,
            autoClearClipboard: autoClear,
          ),
          SecretFieldTile(
            label: '公钥 / Public Key',
            value: d.publicKey,
            monospace: true,
            autoClearClipboard: autoClear,
          ),
          SecretFieldTile(
            label: '私钥口令 (Passphrase)',
            value: d.passphrase,
            isSensitive: true,
            globalMask: mask,
            monospace: true,
            autoClearClipboard: autoClear,
          ),
          SecretFieldTile(
            label: '权限范围 (Scopes)',
            value: d.scopes,
            autoClearClipboard: autoClear,
          ),
          SecretFieldTile(
            label: '到期 / 轮换日期',
            value: d.expiresAt,
            autoClearClipboard: autoClear,
          ),
        ];

      case AssetCategory.identityDoc:
        final d = item.identityDocDetails;
        return [
          SecretFieldTile(
            label: '证件类型',
            value: d.docType,
            autoClearClipboard: autoClear,
          ),
          SecretFieldTile(
            label: '持证人姓名',
            value: d.holderName,
            autoClearClipboard: autoClear,
          ),
          SecretFieldTile(
            label: '证件号码',
            value: d.docNumber,
            isSensitive: true,
            globalMask: mask,
            monospace: true,
            autoClearClipboard: autoClear,
          ),
          SecretFieldTile(
            label: '签发国家 / 地区',
            value: d.nationality,
            autoClearClipboard: autoClear,
          ),
          SecretFieldTile(
            label: '签发机关',
            value: d.issuingAuthority,
            autoClearClipboard: autoClear,
          ),
          SecretFieldTile(
            label: '签发日期',
            value: d.issueDate,
            autoClearClipboard: autoClear,
          ),
          SecretFieldTile(
            label: '有效期至',
            value: d.expiryDate,
            autoClearClipboard: autoClear,
          ),
          SecretFieldTile(
            label: '证件地址',
            value: d.address,
            autoClearClipboard: autoClear,
          ),
        ];

      case AssetCategory.certificate:
        final d = item.certificateDetails;
        return [
          SecretFieldTile(
            label: '证书类型',
            value: d.certType,
            autoClearClipboard: autoClear,
          ),
          SecretFieldTile(
            label: '持有人 / 主体',
            value: d.holderName,
            autoClearClipboard: autoClear,
          ),
          SecretFieldTile(
            label: '证书编号',
            value: d.certNumber,
            monospace: true,
            autoClearClipboard: autoClear,
          ),
          SecretFieldTile(
            label: '颁发机构',
            value: d.issuer,
            autoClearClipboard: autoClear,
          ),
          SecretFieldTile(
            label: '颁发日期',
            value: d.issueDate,
            autoClearClipboard: autoClear,
          ),
          SecretFieldTile(
            label: '有效期至',
            value: d.expiryDate,
            autoClearClipboard: autoClear,
          ),
          SecretFieldTile(
            label: '核验网址',
            value: d.verifyUrl,
            autoClearClipboard: autoClear,
          ),
        ];

      case AssetCategory.custom:
        final d = item.customDetails;
        return [
          SecretFieldTile(
            label: '资产子类型',
            value: d.assetType,
            autoClearClipboard: autoClear,
          ),
          SecretFieldTile(
            label: '标识 / 编号',
            value: d.identifier,
            monospace: true,
            autoClearClipboard: autoClear,
          ),
          SecretFieldTile(
            label: '密钥 / 凭证内容',
            value: d.secret,
            isSensitive: true,
            globalMask: mask,
            monospace: true,
            autoClearClipboard: autoClear,
          ),
          SecretFieldTile(
            label: '到期时间',
            value: d.expiryDate,
            autoClearClipboard: autoClear,
          ),
        ];
    }
  }
}

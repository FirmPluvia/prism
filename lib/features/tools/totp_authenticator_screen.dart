import 'package:material_ui/material_ui.dart';

import '../../core/constants/app_theme.dart';
import '../../core/models/vault_item.dart';
import '../../core/state/vault_controller.dart';
import '../../widgets/asset_avatar.dart';
import '../../widgets/cartoon_theme_decor.dart';
import '../../widgets/totp_code_card.dart';
import '../vault/asset_detail_screen.dart';

class TotpAuthenticatorScreen extends StatefulWidget {
  final VaultController controller;

  const TotpAuthenticatorScreen({super.key, required this.controller});

  @override
  State<TotpAuthenticatorScreen> createState() =>
      _TotpAuthenticatorScreenState();
}

class _TotpAuthenticatorScreenState extends State<TotpAuthenticatorScreen> {
  final _searchCtrl = TextEditingController();

  @override
  void dispose() {
    _searchCtrl.dispose();
    super.dispose();
  }

  void _openItem(VaultItem item) {
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => AssetDetailScreen(
          controller: widget.controller,
          itemId: item.id,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: widget.controller,
      builder: (context, _) {
        final ctrl = widget.controller;
        final scheme = Theme.of(context).colorScheme;
        final query = _searchCtrl.text.trim().toLowerCase();
        final totpItems = ctrl.totpItems.where((item) {
          if (query.isEmpty) return true;
          return item.searchCorpus.contains(query);
        }).toList();

        return Scaffold(
          appBar: AppBar(
            title: const Text('2FA 动态授权码'),
            actions: [
              IconButton(
                tooltip: ctrl.privacyMaskEnabled ? '关闭隐私遮罩' : '开启隐私遮罩',
                onPressed: ctrl.togglePrivacyMask,
                icon: Icon(
                  ctrl.privacyMaskEnabled
                      ? Icons.visibility_off_outlined
                      : Icons.visibility_outlined,
                ),
              ),
              const SizedBox(width: 6),
            ],
          ),
          body: ListView(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 32),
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
              TextField(
                controller: _searchCtrl,
                onChanged: (_) => setState(() {}),
                decoration: InputDecoration(
                  hintText: '搜索绑定了 2FA 的账号或服务...',
                  isDense: true,
                  prefixIcon: const Icon(Icons.search_rounded, size: 20),
                  suffixIcon: _searchCtrl.text.isNotEmpty
                      ? IconButton(
                          onPressed: () {
                            _searchCtrl.clear();
                            setState(() {});
                          },
                          icon: const Icon(Icons.close_rounded, size: 18),
                        )
                      : null,
                ),
              ),
              const SizedBox(height: 14),
              if (totpItems.isEmpty)
                Card(
                  child: Padding(
                    padding: const EdgeInsets.all(24),
                    child: Column(
                      children: [
                        if (ctrl.prefs.themePreset.isCartoon)
                          CartoonMascotBadge(
                            preset: ctrl.prefs.themePreset,
                            size: 64,
                          )
                        else
                          Icon(
                            Icons.security_rounded,
                            size: 40,
                            color: PrismColors.emeraldAccent.withValues(alpha: 0.7),
                          ),
                        const SizedBox(height: 12),
                        const Text(
                          '暂无 2FA 动态令牌',
                          style: TextStyle(
                            fontSize: 15.5,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        const SizedBox(height: 6),
                        Text(
                          query.isEmpty
                              ? '在账号或应用资产中填入 Base32 密钥或 otpauth:// 链接即可在此实时生成 6 位动态授权码。'
                              : '没有匹配「${_searchCtrl.text.trim()}」的 2FA 令牌。',
                          textAlign: TextAlign.center,
                          style: TextStyle(
                            fontSize: 13,
                            color: scheme.onSurfaceVariant,
                          ),
                        ),
                      ],
                    ),
                  ),
                )
              else
                ...totpItems.map(
                  (item) => Padding(
                    padding: const EdgeInsets.only(bottom: 12),
                    child: Card(
                      child: Padding(
                        padding: const EdgeInsets.all(14),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            InkWell(
                              borderRadius: BorderRadius.circular(10),
                              onTap: () => _openItem(item),
                              child: Row(
                                children: [
                                  AssetAvatar(
                                    item: item,
                                    size: 36,
                                    borderRadius: 10,
                                  ),
                                  const SizedBox(width: 10),
                                  Expanded(
                                    child: Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [
                                        Text(
                                          item.title,
                                          maxLines: 1,
                                          overflow: TextOverflow.ellipsis,
                                          style: const TextStyle(
                                            fontWeight: FontWeight.w700,
                                            fontSize: 14.5,
                                          ),
                                        ),
                                        if (item.displaySubtitle.isNotEmpty)
                                          Text(
                                            item.displaySubtitle,
                                            maxLines: 1,
                                            overflow: TextOverflow.ellipsis,
                                            style: TextStyle(
                                              fontSize: 12,
                                              color: scheme.onSurfaceVariant,
                                            ),
                                          ),
                                      ],
                                    ),
                                  ),
                                  Icon(
                                    Icons.chevron_right_rounded,
                                    color: scheme.onSurfaceVariant,
                                  ),
                                ],
                              ),
                            ),
                            const SizedBox(height: 10),
                            TotpCodeCard(
                              secretOrUri: item.totpSecret!,
                              privacyMask: ctrl.privacyMaskEnabled,
                              autoClearClipboard: ctrl.prefs.autoClearClipboard,
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
            ],
          ),
        );
      },
    );
  }
}

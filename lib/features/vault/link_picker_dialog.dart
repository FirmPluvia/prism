import 'package:material_ui/material_ui.dart';

import '../../core/models/asset_link.dart';
import '../../core/models/vault_item.dart';
import '../../core/state/vault_controller.dart';
import '../../widgets/asset_avatar.dart';
import '../../widgets/cartoon_theme_decor.dart';

class LinkPickerResult {
  final VaultItem targetItem;
  final LinkRelationType relationType;
  final String customLabel;
  final String note;

  const LinkPickerResult({
    required this.targetItem,
    required this.relationType,
    this.customLabel = '',
    this.note = '',
  });
}

Future<LinkPickerResult?> showLinkPickerDialog(
  BuildContext context, {
  required VaultController controller,
  required String sourceItemId,
  String sourceTitle = '',
}) {
  return showDialog<LinkPickerResult>(
    context: context,
    builder: (ctx) => _LinkPickerDialog(
      controller: controller,
      sourceItemId: sourceItemId,
      sourceTitle: sourceTitle,
    ),
  );
}

class _LinkPickerDialog extends StatefulWidget {
  final VaultController controller;
  final String sourceItemId;
  final String sourceTitle;

  const _LinkPickerDialog({
    required this.controller,
    required this.sourceItemId,
    required this.sourceTitle,
  });

  @override
  State<_LinkPickerDialog> createState() => _LinkPickerDialogState();
}

class _LinkPickerDialogState extends State<_LinkPickerDialog> {
  final _searchCtrl = TextEditingController();
  final _customLabelCtrl = TextEditingController();
  final _noteCtrl = TextEditingController();
  VaultItem? _selectedTarget;
  LinkRelationType _relation = LinkRelationType.boundEsim;

  @override
  void dispose() {
    _searchCtrl.dispose();
    _customLabelCtrl.dispose();
    _noteCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final query = _searchCtrl.text.trim().toLowerCase();
    final candidates = widget.controller.activeItems
        .where((item) => item.id != widget.sourceItemId)
        .where((item) => query.isEmpty || item.searchCorpus.contains(query))
        .toList();

    return Dialog(
      insetPadding: const EdgeInsets.symmetric(horizontal: 18, vertical: 24),
      shape: RoundedSuperellipseBorder(
        borderRadius: BorderRadius.circular(26),
        side: BorderSide(color: scheme.outline.withValues(alpha: 0.7)),
      ),
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 460, maxHeight: 680),
        child: Padding(
          padding: const EdgeInsets.fromLTRB(18, 16, 18, 16),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              // Header
              Row(
                children: [
                  if (widget.controller.prefs.themePreset.isCartoon)
                    CartoonMascotBadge(
                      preset: widget.controller.prefs.themePreset,
                      size: 38,
                    )
                  else
                    Container(
                      width: 36,
                      height: 36,
                      decoration: BoxDecoration(
                        color: scheme.primary.withValues(alpha: 0.12),
                        borderRadius: BorderRadius.circular(11),
                      ),
                      child: Icon(
                        Icons.add_link_rounded,
                        color: scheme.primary,
                        size: 20,
                      ),
                    ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          widget.sourceTitle.isEmpty
                              ? '建立资产关联'
                              : '为「${widget.sourceTitle}」添加关联',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            fontSize: 16.5,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                        Text(
                          '选择关系类型与目标资产',
                          style: TextStyle(
                            fontSize: 12,
                            color: scheme.onSurfaceVariant,
                          ),
                        ),
                      ],
                    ),
                  ),
                  CartoonCornerDoodle(
                    preset: widget.controller.prefs.themePreset,
                    size: 26,
                  ),
                  IconButton(
                    tooltip: '关闭',
                    visualDensity: VisualDensity.compact,
                    onPressed: () => Navigator.of(context).pop(),
                    icon: const Icon(Icons.close_rounded, size: 20),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              Flexible(
                child: SingleChildScrollView(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        '1. 关联类型',
                        style: TextStyle(
                          fontWeight: FontWeight.w700,
                          fontSize: 12.5,
                          color: scheme.onSurfaceVariant,
                        ),
                      ),
                      const SizedBox(height: 8),
                      Wrap(
                        spacing: 6,
                        runSpacing: 6,
                        children: LinkRelationType.values.map((rel) {
                          final selected = _relation == rel;
                          return ChoiceChip(
                            showCheckmark: false,
                            visualDensity: VisualDensity.compact,
                            label: Text(
                              rel.forwardLabel,
                              style: TextStyle(
                                fontSize: 12.5,
                                fontWeight:
                                    selected ? FontWeight.w700 : FontWeight.w500,
                              ),
                            ),
                            selected: selected,
                            onSelected: (_) => setState(() => _relation = rel),
                          );
                        }).toList(),
                      ),
                      if (_relation == LinkRelationType.custom) ...[
                        const SizedBox(height: 10),
                        TextField(
                          controller: _customLabelCtrl,
                          decoration: const InputDecoration(
                            labelText: '自定义关系名称',
                            hintText: '例如：实名认证证件、家庭组主号',
                            isDense: true,
                          ),
                        ),
                      ],
                      const SizedBox(height: 14),
                      Text(
                        '2. 选择目标资产',
                        style: TextStyle(
                          fontWeight: FontWeight.w700,
                          fontSize: 12.5,
                          color: scheme.onSurfaceVariant,
                        ),
                      ),
                      const SizedBox(height: 8),
                      TextField(
                        controller: _searchCtrl,
                        onChanged: (_) => setState(() {}),
                        decoration: InputDecoration(
                          hintText: '搜索资产名称、卡号、手机号、证件号...',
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
                      const SizedBox(height: 8),
                      ConstrainedBox(
                        constraints: const BoxConstraints(maxHeight: 220),
                        child: candidates.isEmpty
                            ? Container(
                                width: double.infinity,
                                padding: const EdgeInsets.all(20),
                                decoration: BoxDecoration(
                                  color: scheme.surfaceContainerHighest
                                      .withValues(alpha: 0.35),
                                  borderRadius: BorderRadius.circular(14),
                                ),
                                child: Text(
                                  '没有可关联的其他资产',
                                  textAlign: TextAlign.center,
                                  style: TextStyle(
                                    fontSize: 13,
                                    color: scheme.onSurfaceVariant,
                                  ),
                                ),
                              )
                            : ListView.separated(
                                shrinkWrap: true,
                                itemCount: candidates.length,
                                separatorBuilder: (_, _) =>
                                    const SizedBox(height: 6),
                                itemBuilder: (_, idx) {
                                  final item = candidates[idx];
                                  final selected =
                                      _selectedTarget?.id == item.id;
                                  final accent = item.category.accentColor;
                                  return InkWell(
                                    borderRadius: BorderRadius.circular(14),
                                    onTap: () =>
                                        setState(() => _selectedTarget = item),
                                    child: Container(
                                      padding: const EdgeInsets.symmetric(
                                        horizontal: 10,
                                        vertical: 8,
                                      ),
                                      decoration: ShapeDecoration(
                                        color: selected
                                            ? scheme.primary
                                                .withValues(alpha: 0.08)
                                            : scheme.surface,
                                        shape: RoundedSuperellipseBorder(
                                          borderRadius:
                                              BorderRadius.circular(14),
                                          side: BorderSide(
                                            color: selected
                                                ? scheme.primary
                                                : scheme.outline
                                                    .withValues(alpha: 0.8),
                                            width: selected ? 1.4 : 1,
                                          ),
                                        ),
                                      ),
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
                                                Row(
                                                  children: [
                                                    Expanded(
                                                      child: Text(
                                                        item.title,
                                                        maxLines: 1,
                                                        overflow: TextOverflow
                                                            .ellipsis,
                                                        style: TextStyle(
                                                          fontWeight:
                                                              FontWeight.w700,
                                                          fontSize: 13.5,
                                                          color: selected
                                                              ? scheme.primary
                                                              : scheme
                                                                  .onSurface,
                                                        ),
                                                      ),
                                                    ),
                                                    const SizedBox(width: 6),
                                                    Container(
                                                      padding: const EdgeInsets
                                                          .symmetric(
                                                        horizontal: 6,
                                                        vertical: 1.5,
                                                      ),
                                                      decoration: BoxDecoration(
                                                        color: accent.withValues(
                                                            alpha: 0.12),
                                                        borderRadius:
                                                            BorderRadius
                                                                .circular(999),
                                                      ),
                                                      child: Text(
                                                        item.category
                                                            .shortLabel,
                                                        style: TextStyle(
                                                          fontSize: 10,
                                                          fontWeight:
                                                              FontWeight.w700,
                                                          color: accent,
                                                        ),
                                                      ),
                                                    ),
                                                  ],
                                                ),
                                                if (item.displaySubtitle
                                                    .isNotEmpty) ...[
                                                  const SizedBox(height: 2),
                                                  Text(
                                                    item.displaySubtitle,
                                                    maxLines: 1,
                                                    overflow:
                                                        TextOverflow.ellipsis,
                                                    style: TextStyle(
                                                      fontSize: 11.5,
                                                      color: scheme
                                                          .onSurfaceVariant,
                                                    ),
                                                  ),
                                                ],
                                              ],
                                            ),
                                          ),
                                          const SizedBox(width: 6),
                                          Icon(
                                            selected
                                                ? Icons.check_circle_rounded
                                                : Icons.radio_button_unchecked,
                                            size: 20,
                                            color: selected
                                                ? scheme.primary
                                                : scheme.outline,
                                          ),
                                        ],
                                      ),
                                    ),
                                  );
                                },
                              ),
                      ),
                      const SizedBox(height: 12),
                      TextField(
                        controller: _noteCtrl,
                        decoration: const InputDecoration(
                          labelText: '关联说明（可选）',
                          hintText: '例如：用于接收注册验证码 / 每月自动扣费',
                          isDense: true,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 14),
              Row(
                mainAxisAlignment: MainAxisAlignment.end,
                children: [
                  TextButton(
                    onPressed: () => Navigator.of(context).pop(),
                    child: const Text('取消'),
                  ),
                  const SizedBox(width: 8),
                  FilledButton.icon(
                    onPressed: _selectedTarget == null
                        ? null
                        : () => Navigator.of(context).pop(
                              LinkPickerResult(
                                targetItem: _selectedTarget!,
                                relationType: _relation,
                                customLabel: _customLabelCtrl.text.trim(),
                                note: _noteCtrl.text.trim(),
                              ),
                            ),
                    icon: const Icon(Icons.check_rounded, size: 18),
                    label: const Text('确认关联'),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

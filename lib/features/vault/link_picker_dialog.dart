import 'package:material_ui/material_ui.dart';

import '../../core/models/asset_link.dart';
import '../../core/models/vault_item.dart';
import '../../core/state/vault_controller.dart';
import '../../widgets/asset_avatar.dart';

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
    final query = _searchCtrl.text.trim().toLowerCase();
    final candidates = widget.controller.activeItems
        .where((item) => item.id != widget.sourceItemId)
        .where((item) => query.isEmpty || item.searchCorpus.contains(query))
        .toList();

    return AlertDialog(
      title: Text(
        widget.sourceTitle.isEmpty
            ? '建立资产关联'
            : '为「${widget.sourceTitle}」添加关联',
      ),
      content: SizedBox(
        width: 440,
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                '1. 选择关联类型',
                style: TextStyle(fontWeight: FontWeight.w600, fontSize: 13),
              ),
              const SizedBox(height: 8),
              Wrap(
                spacing: 6,
                runSpacing: 6,
                children: LinkRelationType.values.map((rel) {
                  return ChoiceChip(
                    label: Text(rel.forwardLabel),
                    selected: _relation == rel,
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
                  ),
                ),
              ],
              const SizedBox(height: 14),
              const Text(
                '2. 选择目标资产',
                style: TextStyle(fontWeight: FontWeight.w600, fontSize: 13),
              ),
              const SizedBox(height: 8),
              TextField(
                controller: _searchCtrl,
                onChanged: (_) => setState(() {}),
                decoration: const InputDecoration(
                  hintText: '搜索资产名称、卡号尾号、手机号...',
                  prefixIcon: Icon(Icons.search_rounded),
                ),
              ),
              const SizedBox(height: 8),
              ConstrainedBox(
                constraints: const BoxConstraints(maxHeight: 200),
                child: candidates.isEmpty
                    ? const Padding(
                        padding: EdgeInsets.all(16),
                        child: Center(child: Text('没有可关联的其他资产')),
                      )
                    : ListView.builder(
                        shrinkWrap: true,
                        itemCount: candidates.length,
                        itemBuilder: (_, idx) {
                          final item = candidates[idx];
                          final selected = _selectedTarget?.id == item.id;
                          return ListTile(
                            dense: true,
                            selected: selected,
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(10),
                            ),
                            leading: AssetAvatar(
                              item: item,
                              size: 34,
                              borderRadius: 10,
                            ),
                            title: Text(
                              item.title,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                            subtitle: item.displaySubtitle.isEmpty
                                ? null
                                : Text(
                                    item.displaySubtitle,
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                  ),
                            trailing: selected
                                ? const Icon(Icons.check_circle_rounded)
                                : null,
                            onTap: () => setState(() => _selectedTarget = item),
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
                ),
              ),
            ],
          ),
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: const Text('取消'),
        ),
        FilledButton(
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
          child: const Text('确认关联'),
        ),
      ],
    );
  }
}

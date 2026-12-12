import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/models/vault_item.dart';
import '../../core/state/vault_controller.dart';
import '../../widgets/asset_avatar.dart';
import '../../widgets/cartoon_theme_decor.dart';

class TrashScreen extends StatelessWidget {
  final VaultController controller;

  const TrashScreen({super.key, required this.controller});

  Future<void> _confirmEmptyTrash(BuildContext context) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('清空回收站'),
        content: const Text('回收站中的所有资产与附件将被彻底粉碎，无法恢复。确认清空吗？'),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: const Text('取消'),
          ),
          FilledButton(
            onPressed: () => Navigator.of(ctx).pop(true),
            child: const Text('彻底清空'),
          ),
        ],
      ),
    );
    if (ok == true) {
      await controller.emptyTrash();
      if (!context.mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('已清空回收站')),
      );
    }
  }

  Future<void> _confirmPermanentDelete(
    BuildContext context,
    VaultItem item,
  ) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('彻底删除资产'),
        content: Text('确定彻底粉碎「${item.title}」吗？此操作无法撤销。'),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: const Text('取消'),
          ),
          FilledButton(
            onPressed: () => Navigator.of(ctx).pop(true),
            child: const Text('彻底删除'),
          ),
        ],
      ),
    );
    if (ok == true) {
      await controller.permanentlyDeleteItem(item.id);
    }
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final dateFmt = DateFormat('yyyy-MM-dd HH:mm');

    return ListenableBuilder(
      listenable: controller,
      builder: (context, _) {
        final items = controller.deletedItems;
        return Scaffold(
          appBar: AppBar(
            title: Text('回收站 (${items.length})'),
            actions: [
              if (items.isNotEmpty)
                TextButton.icon(
                  onPressed: () => _confirmEmptyTrash(context),
                  icon: Icon(
                    Icons.delete_forever_outlined,
                    size: 18,
                    color: scheme.error,
                  ),
                  label: Text(
                    '清空',
                    style: TextStyle(color: scheme.error),
                  ),
                ),
            ],
          ),
          body: items.isEmpty
              ? Center(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      if (controller.prefs.themePreset.isCartoon)
                        CartoonMascotBadge(
                          preset: controller.prefs.themePreset,
                          size: 68,
                        )
                      else
                        Icon(
                          Icons.delete_outline_rounded,
                          size: 52,
                          color: scheme.onSurfaceVariant,
                        ),
                      const SizedBox(height: 12),
                      const Text(
                        '回收站为空',
                        style: TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      const SizedBox(height: 6),
                      Text(
                        '删除的资产会暂存在此处，可随时恢复或彻底粉碎。',
                        style: TextStyle(
                          color: scheme.onSurfaceVariant,
                          fontSize: 13,
                        ),
                      ),
                    ],
                  ),
                )
              : ListView.separated(
                  padding: const EdgeInsets.fromLTRB(16, 12, 16, 32),
                  itemCount: items.length,
                  separatorBuilder: (_, _) => const SizedBox(height: 10),
                  itemBuilder: (context, index) {
                    final item = items[index];
                    final deletedTime = item.deletedAt?.toLocal();
                    return Card(
                      child: Padding(
                        padding: const EdgeInsets.all(14),
                        child: Row(
                          children: [
                            AssetAvatar(item: item, size: 42),
                            const SizedBox(width: 12),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    item.title,
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: const TextStyle(
                                      fontWeight: FontWeight.w700,
                                      fontSize: 15,
                                    ),
                                  ),
                                  const SizedBox(height: 2),
                                  Text(
                                    [
                                      item.category.shortLabel,
                                      if (deletedTime != null)
                                        '删除于 ${dateFmt.format(deletedTime)}',
                                    ].join(' · '),
                                    style: TextStyle(
                                      fontSize: 12,
                                      color: scheme.onSurfaceVariant,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            IconButton(
                              tooltip: '恢复资产',
                              onPressed: () async {
                                await controller.restoreItem(item.id);
                                if (!context.mounted) return;
                                ScaffoldMessenger.of(context).showSnackBar(
                                  SnackBar(
                                    content: Text('已恢复「${item.title}」'),
                                  ),
                                );
                              },
                              icon: Icon(
                                Icons.restore_from_trash_rounded,
                                color: scheme.primary,
                              ),
                            ),
                            IconButton(
                              tooltip: '彻底删除',
                              onPressed: () =>
                                  _confirmPermanentDelete(context, item),
                              icon: Icon(
                                Icons.delete_forever_outlined,
                                color: scheme.error,
                              ),
                            ),
                          ],
                        ),
                      ),
                    );
                  },
                ),
        );
      },
    );
  }
}

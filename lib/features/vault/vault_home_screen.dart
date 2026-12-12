import 'dart:convert';
import 'dart:typed_data';

import 'package:file_picker/file_picker.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/constants/app_theme.dart';
import '../../core/models/asset_category.dart';
import '../../core/models/vault_item.dart';
import '../../core/state/vault_controller.dart';
import '../../core/storage/vault_storage.dart';
import '../../core/utils/card_utils.dart';
import '../../core/utils/clipboard_helper.dart';
import '../../core/utils/esim_utils.dart';
import '../../widgets/asset_avatar.dart';
import '../../widgets/cartoon_theme_decor.dart';
import '../../widgets/prism_glass_surface.dart';
import 'asset_detail_screen.dart';
import 'asset_editor_screen.dart';
import 'trash_screen.dart';

enum VaultSortMode {
  updatedDesc('最近更新'),
  titleAsc('名称排序'),
  linksDesc('关联最多'),
  expiryAsc('到期优先');

  final String label;
  const VaultSortMode(this.label);
}

class VaultHomeScreen extends StatefulWidget {
  final VaultController controller;
  final ValueChanged<String>? onOpenGraphForItem;
  final double topInset;
  final double bottomInset;

  const VaultHomeScreen({
    super.key,
    required this.controller,
    this.onOpenGraphForItem,
    this.topInset = 0,
    this.bottomInset = 24,
  });

  @override
  State<VaultHomeScreen> createState() => _VaultHomeScreenState();
}

class _VaultHomeScreenState extends State<VaultHomeScreen> {
  final _searchCtrl = TextEditingController();
  AssetCategory? _selectedCategory;
  String? _selectedTag;
  bool _favoritesOnly = false;
  VaultSortMode _sortMode = VaultSortMode.updatedDesc;
  bool _selectionMode = false;
  final Set<String> _selectedIds = <String>{};

  @override
  void dispose() {
    _searchCtrl.dispose();
    super.dispose();
  }

  void _toggleSelection(String id) {
    setState(() {
      if (_selectedIds.contains(id)) {
        _selectedIds.remove(id);
        if (_selectedIds.isEmpty) _selectionMode = false;
      } else {
        _selectionMode = true;
        _selectedIds.add(id);
      }
    });
  }

  Future<void> _batchAddTag() async {
    if (_selectedIds.isEmpty) return;
    final ctrl = TextEditingController();
    final tag = await showDialog<String>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text('为已选 ${_selectedIds.length} 项添加标签'),
        content: TextField(
          controller: ctrl,
          autofocus: true,
          decoration: const InputDecoration(labelText: '标签名称（如：主力、海外）'),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(),
            child: const Text('取消'),
          ),
          FilledButton(
            onPressed: () => Navigator.of(ctx).pop(ctrl.text.trim()),
            child: const Text('添加'),
          ),
        ],
      ),
    );
    ctrl.dispose();
    if (tag == null || tag.isEmpty) return;
    await widget.controller.batchAddTag(_selectedIds, tag);
    if (!mounted) return;
    setState(() {
      _selectionMode = false;
      _selectedIds.clear();
    });
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text('已批量添加标签 #$tag')),
    );
  }

  Future<void> _batchDelete() async {
    if (_selectedIds.isEmpty) return;
    final count = _selectedIds.length;
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('移入回收站'),
        content: Text('确定将选中的 $count 项资产移入回收站吗？可在回收站中随时恢复。'),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: const Text('取消'),
          ),
          FilledButton(
            onPressed: () => Navigator.of(ctx).pop(true),
            child: const Text('移入回收站'),
          ),
        ],
      ),
    );
    if (ok != true) return;
    await widget.controller.batchDeleteItems(_selectedIds);
    if (!mounted) return;
    setState(() {
      _selectionMode = false;
      _selectedIds.clear();
    });
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text('已将 $count 项资产移入回收站')),
    );
  }

  Future<void> _batchExport() async {
    if (_selectedIds.isEmpty) return;
    final pwdCtrl = TextEditingController();
    final pwd = await showDialog<String>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text('加密导出已选 ${_selectedIds.length} 项'),
        content: TextField(
          controller: pwdCtrl,
          obscureText: true,
          decoration: const InputDecoration(
            labelText: '导出加密密码（留空则使用当前主密码）',
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(),
            child: const Text('取消'),
          ),
          FilledButton(
            onPressed: () => Navigator.of(ctx).pop(pwdCtrl.text),
            child: const Text('导出 .prism'),
          ),
        ],
      ),
    );
    pwdCtrl.dispose();
    if (pwd == null || !mounted) return;
    final encrypted = await widget.controller.exportSelectedItemsEncrypted(
      _selectedIds,
      exportPassword: pwd,
    );
    final bytes = Uint8List.fromList(utf8.encode(encrypted));
    await FilePicker.saveFile(
      dialogTitle: '保存选中资产备份',
      fileName: 'prism-selected-${DateTime.now().millisecondsSinceEpoch}.prism',
      bytes: bytes,
    );
    if (!mounted) return;
    setState(() {
      _selectionMode = false;
      _selectedIds.clear();
    });
  }

  int _expiryScore(VaultItem item) {
    if (item.category == AssetCategory.esim) {
      return EsimUtils.daysRemaining(item.esimDetails.expiryDate) ?? 999999;
    }
    if (item.category == AssetCategory.bankCard) {
      return CardUtils.daysUntilExpiry(item.bankCardDetails.expiryDate) ??
          999999;
    }
    if (item.category == AssetCategory.developerKey) {
      return EsimUtils.daysRemaining(item.developerKeyDetails.expiresAt) ??
          999999;
    }
    if (item.category == AssetCategory.identityDoc) {
      return EsimUtils.daysRemaining(item.identityDocDetails.expiryDate) ??
          999999;
    }
    if (item.category == AssetCategory.certificate) {
      return EsimUtils.daysRemaining(item.certificateDetails.expiryDate) ??
          999999;
    }
    return 999999;
  }

  List<VaultItem> _filteredItems(List<VaultItem> all) {
    final query = _searchCtrl.text.trim().toLowerCase();
    final list = all.where((item) {
      if (_selectedCategory != null && item.category != _selectedCategory) {
        return false;
      }
      if (_favoritesOnly && !item.isFavorite) {
        return false;
      }
      if (_selectedTag != null && !item.tags.contains(_selectedTag)) {
        return false;
      }
      if (query.isNotEmpty && !item.searchCorpus.contains(query)) {
        return false;
      }
      return true;
    }).toList();

    list.sort((a, b) {
      if (_sortMode != VaultSortMode.expiryAsc &&
          a.isFavorite != b.isFavorite) {
        return a.isFavorite ? -1 : 1;
      }
      switch (_sortMode) {
        case VaultSortMode.updatedDesc:
          return b.updatedAt.compareTo(a.updatedAt);
        case VaultSortMode.titleAsc:
          return a.title.toLowerCase().compareTo(b.title.toLowerCase());
        case VaultSortMode.linksDesc:
          final cmp = widget.controller
              .linkCountForItem(b.id)
              .compareTo(widget.controller.linkCountForItem(a.id));
          return cmp != 0 ? cmp : b.updatedAt.compareTo(a.updatedAt);
        case VaultSortMode.expiryAsc:
          final cmp = _expiryScore(a).compareTo(_expiryScore(b));
          return cmp != 0 ? cmp : b.updatedAt.compareTo(a.updatedAt);
      }
    });
    return list;
  }

  Future<void> _openEditor({AssetCategory? initialCategory}) async {
    await Navigator.of(context).push<void>(
      MaterialPageRoute(
        builder: (_) => AssetEditorScreen(
          controller: widget.controller,
          initialCategory: initialCategory,
        ),
      ),
    );
  }

  Future<void> _openDetail(VaultItem item) async {
    await Navigator.of(context).push<void>(
      MaterialPageRoute(
        builder: (_) => AssetDetailScreen(
          controller: widget.controller,
          itemId: item.id,
          onOpenGraphForItem: widget.onOpenGraphForItem,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final ctrl = widget.controller;
    final all = ctrl.activeItems;
    final filtered = _filteredItems(all);
    final scheme = Theme.of(context).colorScheme;

    final categoryCounts = <AssetCategory, int>{
      for (final c in AssetCategory.values) c: 0,
    };
    final allTags = <String>{};
    for (final item in all) {
      categoryCounts[item.category] = (categoryCounts[item.category] ?? 0) + 1;
      allTags.addAll(item.tags);
    }

    final expiringCount = ctrl.expiringEsims.length +
        ctrl.expiringBankCards.length +
        ctrl.expiringDeveloperKeys.length;

    return Stack(
      children: [
        ListView(
          padding: EdgeInsets.fromLTRB(
            16,
            widget.topInset + 8,
            16,
            widget.bottomInset + 86,
          ),
          children: [
            CartoonGreetingBanner(
              preset: ctrl.prefs.themePreset,
              itemCount: all.length,
            ),
            // Aligned search bar + sort + favorite toggle
            Row(
              crossAxisAlignment: CrossAxisAlignment.center,
              children: [
                Expanded(
                  child: TextField(
                    controller: _searchCtrl,
                    onChanged: (_) => setState(() {}),
                    decoration: InputDecoration(
                      hintText: '搜索名称、卡号、手机号、AK/域名、标签...',
                      isDense: true,
                      contentPadding: const EdgeInsets.symmetric(
                        horizontal: 14,
                        vertical: 11,
                      ),
                      fillColor: scheme.surface,
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(16),
                        borderSide: BorderSide(color: scheme.outline),
                      ),
                      enabledBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(16),
                        borderSide: BorderSide(color: scheme.outline),
                      ),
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
                ),
                const SizedBox(width: 6),
                DecoratedBox(
                  decoration: ShapeDecoration(
                    color: scheme.surface,
                    shape: RoundedSuperellipseBorder(
                      borderRadius: BorderRadius.circular(14),
                      side: BorderSide(color: scheme.outline),
                    ),
                  ),
                  child: SizedBox(
                    width: 40,
                    height: 40,
                    child: PopupMenuButton<VaultSortMode>(
                      tooltip: '排序：${_sortMode.label}',
                      padding: EdgeInsets.zero,
                      initialValue: _sortMode,
                      onSelected: (mode) => setState(() => _sortMode = mode),
                      icon: Icon(
                        Icons.sort_rounded,
                        size: 20,
                        color: _sortMode == VaultSortMode.updatedDesc
                            ? scheme.onSurfaceVariant
                            : scheme.primary,
                      ),
                      itemBuilder: (_) => VaultSortMode.values
                          .map(
                            (m) => PopupMenuItem(
                              value: m,
                              child: Row(
                                children: [
                                  Icon(
                                    _sortMode == m
                                        ? Icons.check_rounded
                                        : Icons.circle_outlined,
                                    size: 17,
                                    color: _sortMode == m
                                        ? scheme.primary
                                        : Colors.transparent,
                                  ),
                                  const SizedBox(width: 8),
                                  Text(m.label),
                                ],
                              ),
                            ),
                          )
                          .toList(),
                    ),
                  ),
                ),
                const SizedBox(width: 6),
                Material(
                  color: _favoritesOnly
                      ? PrismColors.amberAccent.withValues(alpha: 0.14)
                      : scheme.surface,
                  shape: RoundedSuperellipseBorder(
                    borderRadius: BorderRadius.circular(14),
                    side: BorderSide(
                      color: _favoritesOnly
                          ? PrismColors.amberAccent.withValues(alpha: 0.45)
                          : scheme.outline,
                    ),
                  ),
                  child: InkWell(
                    customBorder: RoundedSuperellipseBorder(
                      borderRadius: BorderRadius.circular(14),
                    ),
                    onTap: () =>
                        setState(() => _favoritesOnly = !_favoritesOnly),
                    child: SizedBox(
                      width: 40,
                      height: 40,
                      child: Tooltip(
                        message: _favoritesOnly ? '显示全部' : '仅看收藏',
                        child: Center(
                          child: Icon(
                            _favoritesOnly
                                ? Icons.star_rounded
                                : Icons.star_outline_rounded,
                            size: 20,
                            color: _favoritesOnly
                                ? PrismColors.amberAccent
                                : scheme.onSurfaceVariant,
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 6),
                Material(
                  color: _selectionMode
                      ? scheme.primary.withValues(alpha: 0.14)
                      : scheme.surface,
                  shape: RoundedSuperellipseBorder(
                    borderRadius: BorderRadius.circular(14),
                    side: BorderSide(
                      color: _selectionMode
                          ? scheme.primary.withValues(alpha: 0.45)
                          : scheme.outline,
                    ),
                  ),
                  child: InkWell(
                    customBorder: RoundedSuperellipseBorder(
                      borderRadius: BorderRadius.circular(14),
                    ),
                    onTap: () => setState(() {
                      _selectionMode = !_selectionMode;
                      if (!_selectionMode) _selectedIds.clear();
                    }),
                    child: SizedBox(
                      width: 40,
                      height: 40,
                      child: Tooltip(
                        message: _selectionMode ? '退出批量管理' : '批量管理',
                        child: Center(
                          child: Icon(
                            _selectionMode
                                ? Icons.checklist_rtl_rounded
                                : Icons.checklist_rounded,
                            size: 20,
                            color: _selectionMode
                                ? scheme.primary
                                : scheme.onSurfaceVariant,
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 6),
                Material(
                  color: scheme.surface,
                  shape: RoundedSuperellipseBorder(
                    borderRadius: BorderRadius.circular(14),
                    side: BorderSide(color: scheme.outline),
                  ),
                  child: InkWell(
                    customBorder: RoundedSuperellipseBorder(
                      borderRadius: BorderRadius.circular(14),
                    ),
                    onTap: () => Navigator.of(context).push(
                      MaterialPageRoute(
                        builder: (_) => TrashScreen(controller: ctrl),
                      ),
                    ),
                    child: SizedBox(
                      width: 40,
                      height: 40,
                      child: Tooltip(
                        message: '回收站 (${ctrl.deletedItems.length})',
                        child: Center(
                          child: Badge(
                            isLabelVisible: ctrl.deletedItems.isNotEmpty,
                            label: Text('${ctrl.deletedItems.length}'),
                            child: Icon(
                              Icons.delete_outline_rounded,
                              size: 20,
                              color: scheme.onSurfaceVariant,
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),

            // Category chips
            SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: Row(
                children: [
                  ChoiceChip(
                    showCheckmark: false,
                    label: Text('全部 (${all.length})'),
                    selected: _selectedCategory == null,
                    onSelected: (_) => setState(() => _selectedCategory = null),
                  ),
                  const SizedBox(width: 8),
                  ...AssetCategory.values.map((cat) {
                    final count = categoryCounts[cat] ?? 0;
                    return Padding(
                      padding: const EdgeInsets.only(right: 8),
                      child: ChoiceChip(
                        showCheckmark: false,
                        avatar: Icon(
                          cat.icon,
                          size: 16,
                          color: cat.accentColor,
                        ),
                        label: Text('${cat.shortLabel} ($count)'),
                        selected: _selectedCategory == cat,
                        onSelected: (_) => setState(() {
                          _selectedCategory =
                              _selectedCategory == cat ? null : cat;
                        }),
                      ),
                    );
                  }),
                ],
              ),
            ),

            // Tag filter row
            if (allTags.isNotEmpty) ...[
              const SizedBox(height: 8),
              SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                child: Row(
                  children: [
                    Icon(Icons.sell_outlined,
                        size: 15, color: scheme.onSurfaceVariant),
                    const SizedBox(width: 6),
                    ...allTags.map((tag) {
                      final selected = _selectedTag == tag;
                      return Padding(
                        padding: const EdgeInsets.only(right: 6),
                        child: FilterChip(
                          showCheckmark: false,
                          visualDensity: VisualDensity.compact,
                          label:
                              Text('#$tag', style: const TextStyle(fontSize: 12)),
                          selected: selected,
                          onSelected: (_) => setState(() {
                            _selectedTag = selected ? null : tag;
                          }),
                        ),
                      );
                    }),
                  ],
                ),
              ),
            ],

            // Expiring alert banner (tappable to sort by expiry)
            if (expiringCount > 0 && _searchCtrl.text.isEmpty) ...[
              const SizedBox(height: 12),
              InkWell(
                borderRadius: BorderRadius.circular(16),
                onTap: () => setState(() {
                  _selectedCategory = null;
                  _sortMode = VaultSortMode.expiryAsc;
                }),
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 14,
                    vertical: 12,
                  ),
                  decoration: ShapeDecoration(
                    color: PrismColors.amberAccent.withValues(alpha: 0.12),
                    shape: RoundedSuperellipseBorder(
                      borderRadius: BorderRadius.circular(16),
                      side: BorderSide(
                        color: PrismColors.amberAccent.withValues(alpha: 0.45),
                      ),
                    ),
                  ),
                  child: Row(
                    children: [
                      const Icon(
                        Icons.notifications_active_outlined,
                        color: PrismColors.amberAccent,
                        size: 20,
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Text(
                          '有 $expiringCount 项 eSIM 保号、银行卡或开发密钥即将/已经到期，点击按到期优先排序。',
                          style: const TextStyle(fontSize: 13),
                        ),
                      ),
                      const Icon(
                        Icons.chevron_right_rounded,
                        size: 18,
                        color: PrismColors.amberAccent,
                      ),
                    ],
                  ),
                ),
              ),
            ],

            const SizedBox(height: 14),

            if (filtered.isEmpty)
              _EmptyVaultPlaceholder(
                hasAnyItems: all.isNotEmpty,
                themePreset: ctrl.prefs.themePreset,
                onCreate: () => _openEditor(initialCategory: _selectedCategory),
              )
            else
              LayoutBuilder(
                builder: (context, constraints) {
                  final maxW = constraints.maxWidth;
                  final cols = maxW >= 1060 ? 3 : (maxW >= 680 ? 2 : 1);
                  if (cols == 1) {
                    return Column(
                      children: filtered
                          .map((item) => Padding(
                                padding: const EdgeInsets.only(bottom: 10),
                                child: _AssetGridCard(
                                  item: item,
                                  controller: ctrl,
                                  selectionMode: _selectionMode,
                                  selected: _selectedIds.contains(item.id),
                                  onLongPress: () => _toggleSelection(item.id),
                                  onTap: () => _selectionMode
                                      ? _toggleSelection(item.id)
                                      : _openDetail(item),
                                ),
                              ))
                          .toList(),
                    );
                  }

                  const spacing = 12.0;
                  final itemWidth = (maxW - spacing * (cols - 1)) / cols;
                  return Wrap(
                    spacing: spacing,
                    runSpacing: spacing,
                    children: filtered
                        .map((item) => SizedBox(
                              width: itemWidth,
                              child: _AssetGridCard(
                                item: item,
                                controller: ctrl,
                                selectionMode: _selectionMode,
                                selected: _selectedIds.contains(item.id),
                                onLongPress: () => _toggleSelection(item.id),
                                onTap: () => _selectionMode
                                    ? _toggleSelection(item.id)
                                    : _openDetail(item),
                              ),
                            ))
                        .toList(),
                  );
                },
              ),
          ],
        ),
        if (_selectionMode)
          Positioned(
            left: 16,
            right: 16,
            bottom: widget.bottomInset + 12,
            child: PrismGlassSurface(
              variant: PrismGlassVariant.regular,
              elevated: true,
              child: Padding(
                padding:
                    const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                child: Row(
                  children: [
                    TextButton(
                      onPressed: () {
                        setState(() {
                          if (_selectedIds.length == filtered.length) {
                            _selectedIds.clear();
                          } else {
                            _selectedIds
                              ..clear()
                              ..addAll(filtered.map((e) => e.id));
                          }
                        });
                      },
                      child: Text(
                        _selectedIds.length == filtered.length
                            ? '取消全选'
                            : '全选 (${_selectedIds.length})',
                      ),
                    ),
                    const Spacer(),
                    IconButton(
                      tooltip: '批量收藏',
                      onPressed: _selectedIds.isEmpty
                          ? null
                          : () async {
                              await ctrl.batchSetFavorite(_selectedIds, true);
                              if (!mounted) return;
                              setState(() {
                                _selectionMode = false;
                                _selectedIds.clear();
                              });
                            },
                      icon: const Icon(Icons.star_rounded, size: 20),
                    ),
                    IconButton(
                      tooltip: '批量加标签',
                      onPressed: _selectedIds.isEmpty ? null : _batchAddTag,
                      icon: const Icon(Icons.label_outline_rounded, size: 20),
                    ),
                    IconButton(
                      tooltip: '批量导出',
                      onPressed: _selectedIds.isEmpty ? null : _batchExport,
                      icon: const Icon(Icons.ios_share_rounded, size: 20),
                    ),
                    IconButton(
                      tooltip: '移入回收站',
                      onPressed: _selectedIds.isEmpty ? null : _batchDelete,
                      icon: Icon(
                        Icons.delete_outline_rounded,
                        size: 20,
                        color: scheme.error,
                      ),
                    ),
                    IconButton(
                      tooltip: '关闭批量模式',
                      onPressed: () => setState(() {
                        _selectionMode = false;
                        _selectedIds.clear();
                      }),
                      icon: const Icon(Icons.close_rounded, size: 20),
                    ),
                  ],
                ),
              ),
            ),
          )
        else
          Positioned(
            right: 16,
            bottom: widget.bottomInset + 12,
            child: PrismGlassSurface(
              variant: PrismGlassVariant.tinted,
              tintColor: scheme.primary,
              elevated: true,
              child: Material(
                type: MaterialType.transparency,
                child: InkWell(
                  borderRadius: BorderRadius.circular(24),
                  onTap: () => _openEditor(initialCategory: _selectedCategory),
                  child: SizedBox(
                    height: 48,
                    child: Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 18),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(
                            ctrl.prefs.themePreset.isCartoon
                                ? Icons.auto_awesome_rounded
                                : Icons.add_rounded,
                            color: Colors.white,
                            size: 20,
                          ),
                          const SizedBox(width: 6),
                          const Text(
                            '新增资产',
                            style: TextStyle(
                              color: Colors.white,
                              fontWeight: FontWeight.w700,
                              fontSize: 14,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
      ],
    );
  }
}

class _AssetGridCard extends StatelessWidget {
  final VaultItem item;
  final VaultController controller;
  final VoidCallback onTap;
  final VoidCallback? onLongPress;
  final bool selectionMode;
  final bool selected;

  const _AssetGridCard({
    required this.item,
    required this.controller,
    required this.onTap,
    this.onLongPress,
    this.selectionMode = false,
    this.selected = false,
  });

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final linkCount = controller.linkCountForItem(item.id);
    final mask = controller.privacyMaskEnabled;

    String? statusBadge;
    Color statusColor = scheme.secondary;

    if (item.category == AssetCategory.esim) {
      final esim = item.esimDetails;
      final days = EsimUtils.daysRemaining(esim.expiryDate);
      final st = EsimUtils.evaluateKeepAliveStatus(esim.expiryDate);
      if (days != null) {
        statusBadge = days < 0 ? '逾期 ${-days} 天' : '保号剩 $days 天';
        switch (st) {
          case KeepAliveStatus.expired:
            statusColor = PrismColors.roseAccent;
          case KeepAliveStatus.urgent:
            statusColor = PrismColors.amberAccent;
          case KeepAliveStatus.upcoming:
            statusColor = const Color(0xFF38BDF8);
          case KeepAliveStatus.healthy:
            statusColor = PrismColors.emeraldAccent;
          case KeepAliveStatus.none:
            break;
        }
      }
    } else if (item.category == AssetCategory.bankCard) {
      final card = item.bankCardDetails;
      final days = CardUtils.daysUntilExpiry(card.expiryDate);
      if (card.last4.isNotEmpty) {
        statusBadge = mask ? '•••• ${card.last4}' : card.network;
        statusColor = PrismColors.amberAccent;
      }
      if (days != null && days <= 60) {
        statusBadge = days < 0 ? '卡已过期' : '$days天后到期';
        statusColor = PrismColors.roseAccent;
      }
    } else if (item.category == AssetCategory.developerKey) {
      final devKey = item.developerKeyDetails;
      final days = EsimUtils.daysRemaining(devKey.expiresAt);
      if (days != null && days <= 30) {
        statusBadge = days < 0 ? '密钥已过期' : '$days天后过期';
        statusColor =
            days <= 14 ? PrismColors.roseAccent : PrismColors.amberAccent;
      } else if (devKey.environment.isNotEmpty) {
        statusBadge = devKey.environment;
        statusColor = item.category.accentColor;
      } else if (devKey.keyType.isNotEmpty) {
        statusBadge = devKey.keyType;
        statusColor = item.category.accentColor;
      }
    } else if (item.category == AssetCategory.identityDoc) {
      final doc = item.identityDocDetails;
      final days = EsimUtils.daysRemaining(doc.expiryDate);
      if (days != null && days <= 90) {
        statusBadge = days < 0 ? '证件已过期' : '$days天后到期';
        statusColor =
            days <= 30 ? PrismColors.roseAccent : PrismColors.amberAccent;
      } else if (doc.docType.isNotEmpty) {
        statusBadge = doc.docType;
        statusColor = item.category.accentColor;
      }
    } else if (item.category == AssetCategory.certificate) {
      final cert = item.certificateDetails;
      final days = EsimUtils.daysRemaining(cert.expiryDate);
      if (days != null && days <= 90) {
        statusBadge = days < 0 ? '证书已过期' : '$days天后到期';
        statusColor =
            days <= 30 ? PrismColors.roseAccent : PrismColors.amberAccent;
      } else if (cert.certType.isNotEmpty) {
        statusBadge = cert.certType;
        statusColor = item.category.accentColor;
      }
    } else if (item.totpSecret != null) {
      statusBadge = '2FA';
      statusColor = PrismColors.emeraldAccent;
    }

    ({String label, String value, bool sensitive})? quickCopy;
    switch (item.category) {
      case AssetCategory.account:
        final p = item.accountDetails.password;
        if (p.isNotEmpty) {
          quickCopy = (label: '密码', value: p, sensitive: true);
        } else if (item.accountDetails.username.isNotEmpty) {
          quickCopy = (
            label: '用户名',
            value: item.accountDetails.username,
            sensitive: false,
          );
        }
      case AssetCategory.bankCard:
        final digits = CardUtils.digitsOnly(item.bankCardDetails.cardNumber);
        if (digits.isNotEmpty) {
          quickCopy = (label: '卡号', value: digits, sensitive: true);
        }
      case AssetCategory.esim:
        final phone = item.esimDetails.phoneNumber;
        if (phone.isNotEmpty) {
          quickCopy = (label: '号码', value: phone, sensitive: false);
        } else if (item.esimDetails.lpaString.isNotEmpty) {
          quickCopy = (
            label: 'LPA',
            value: item.esimDetails.lpaString,
            sensitive: true,
          );
        }
      case AssetCategory.developerKey:
        final dev = item.developerKeyDetails;
        if (dev.secretKey.isNotEmpty) {
          quickCopy = (label: '密钥', value: dev.secretKey, sensitive: true);
        } else if (dev.accessKeyId.isNotEmpty) {
          quickCopy = (label: 'Key ID', value: dev.accessKeyId, sensitive: false);
        } else if (dev.publicKey.isNotEmpty) {
          quickCopy = (label: '公钥', value: dev.publicKey, sensitive: false);
        }
      case AssetCategory.identityDoc:
        final doc = item.identityDocDetails;
        if (doc.docNumber.isNotEmpty) {
          quickCopy = (label: '证件号', value: doc.docNumber, sensitive: true);
        }
      case AssetCategory.certificate:
        final cert = item.certificateDetails;
        if (cert.certNumber.isNotEmpty) {
          quickCopy = (label: '证书号', value: cert.certNumber, sensitive: false);
        }
      case AssetCategory.custom:
        final c = item.customDetails;
        if (c.secret.isNotEmpty) {
          quickCopy = (label: '密钥', value: c.secret, sensitive: true);
        } else if (c.identifier.isNotEmpty) {
          quickCopy = (label: '标识', value: c.identifier, sensitive: false);
        }
    }

    return Card(
      shape: selected
          ? RoundedSuperellipseBorder(
              borderRadius: BorderRadius.circular(16),
              side: BorderSide(color: scheme.primary, width: 1.8),
            )
          : null,
      child: InkWell(
        borderRadius: BorderRadius.circular(16),
        onTap: onTap,
        onLongPress: onLongPress,
        child: Stack(
          children: [
            Padding(
              padding: const EdgeInsets.all(14),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  if (selectionMode) ...[
                    Icon(
                      selected
                          ? Icons.check_circle_rounded
                          : Icons.radio_button_unchecked_rounded,
                      color: selected
                          ? scheme.primary
                          : scheme.onSurfaceVariant,
                      size: 22,
                    ),
                    const SizedBox(width: 10),
                  ],
                  AssetAvatar(item: item, size: 42, borderRadius: 12),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Expanded(
                              child: Text(
                                item.title,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(
                                  fontWeight: FontWeight.w700,
                                  fontSize: 15,
                                ),
                              ),
                            ),
                            if (item.isFavorite)
                              const Padding(
                                padding: EdgeInsets.only(left: 4),
                                child: Icon(
                                  Icons.star_rounded,
                                  size: 16,
                                  color: PrismColors.amberAccent,
                                ),
                              ),
                          ],
                        ),
                        const SizedBox(height: 2),
                        Text(
                          item.displaySubtitle.isEmpty
                              ? item.category.label
                              : item.displaySubtitle,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            fontSize: 12.5,
                            color: scheme.onSurfaceVariant,
                          ),
                        ),
                      ],
                    ),
                  ),
                  if (quickCopy != null)
                    IconButton(
                      tooltip: '复制${quickCopy.label}',
                      visualDensity: VisualDensity.compact,
                      onPressed: () => ClipboardHelper.copyText(
                        context,
                        label: quickCopy!.label,
                        value: quickCopy.value,
                        isSensitive: quickCopy.sensitive,
                        autoClear: controller.prefs.autoClearClipboard,
                      ),
                      icon: Icon(
                        Icons.copy_rounded,
                        size: 18,
                        color: scheme.onSurfaceVariant,
                      ),
                    ),
                ],
              ),
              const SizedBox(height: 10),
              Wrap(
                spacing: 6,
                runSpacing: 6,
                children: [
                  _MiniPill(
                    label: item.category.shortLabel,
                    color: item.category.accentColor,
                  ),
                  if (statusBadge != null)
                    _MiniPill(
                      label: statusBadge,
                      color: statusColor,
                    ),
                  if (linkCount > 0)
                    _MiniPill(
                      icon: Icons.hub_outlined,
                      label: '$linkCount 关联',
                      color: PrismColors.indigoAccent,
                    ),
                  ...item.tags.take(2).map(
                        (tag) => _MiniPill(
                          label: '#$tag',
                          color: scheme.onSurfaceVariant,
                        ),
                      ),
                ],
              ),
            ],
          ),
            ),
            if (controller.prefs.themePreset.isCartoon)
              Positioned(
                right: 8,
                bottom: 6,
                child: IgnorePointer(
                  child: CartoonCornerDoodle(
                    preset: controller.prefs.themePreset,
                    size: 26,
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

class _MiniPill extends StatelessWidget {
  final String label;
  final Color color;
  final IconData? icon;

  const _MiniPill({
    required this.label,
    required this.color,
    this.icon,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.13),
        borderRadius: BorderRadius.circular(8),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (icon != null) ...[
            Icon(icon, size: 12, color: color),
            const SizedBox(width: 4),
          ],
          Text(
            label,
            style: TextStyle(
              fontSize: 11,
              fontWeight: FontWeight.w600,
              color: color,
            ),
          ),
        ],
      ),
    );
  }
}

class _EmptyVaultPlaceholder extends StatelessWidget {
  final bool hasAnyItems;
  final ThemePresetPreference themePreset;
  final VoidCallback onCreate;

  const _EmptyVaultPlaceholder({
    required this.hasAnyItems,
    required this.themePreset,
    required this.onCreate,
  });

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(28),
        child: Column(
          children: [
            if (!hasAnyItems && themePreset.isCartoon)
              CartoonMascotBadge(preset: themePreset, size: 68)
            else
              Icon(
                hasAnyItems
                    ? Icons.filter_list_off_rounded
                    : Icons.shield_outlined,
                size: 46,
                color: scheme.onSurfaceVariant,
              ),
            const SizedBox(height: 12),
            Text(
              hasAnyItems ? '没有匹配的资产记录' : '保险库还是空的',
              style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700),
            ),
            const SizedBox(height: 6),
            Text(
              hasAnyItems
                  ? '尝试更换关键词或清除分类/标签筛选条件'
                  : '开始记录账号密码、银行卡、SIM 卡与资产关联关系',
              textAlign: TextAlign.center,
              style: TextStyle(color: scheme.onSurfaceVariant, fontSize: 13),
            ),
            const SizedBox(height: 16),
            FilledButton.icon(
              onPressed: onCreate,
              icon: const Icon(Icons.add_rounded),
              label: const Text('新增第一项资产'),
            ),
          ],
        ),
      ),
    );
  }
}

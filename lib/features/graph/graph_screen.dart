import 'dart:math';

import 'package:material_ui/material_ui.dart';

import '../../core/constants/app_theme.dart';
import '../../core/models/asset_category.dart';
import '../../core/models/asset_link.dart';
import '../../core/models/vault_item.dart';
import '../../core/state/vault_controller.dart';
import '../vault/asset_detail_screen.dart';
import '../vault/link_picker_dialog.dart';

enum GraphMode { global, focus }

class GraphScreen extends StatefulWidget {
  final VaultController controller;
  final String? initialFocusItemId;

  const GraphScreen({
    super.key,
    required this.controller,
    this.initialFocusItemId,
  });

  @override
  State<GraphScreen> createState() => _GraphScreenState();
}

class _GraphScreenState extends State<GraphScreen> {
  GraphMode _mode = GraphMode.global;
  String? _focusItemId;

  @override
  void initState() {
    super.initState();
    if (widget.initialFocusItemId != null) {
      _focusItemId = widget.initialFocusItemId;
      _mode = GraphMode.focus;
    }
  }

  @override
  void didUpdateWidget(covariant GraphScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.initialFocusItemId != null &&
        widget.initialFocusItemId != oldWidget.initialFocusItemId) {
      setState(() {
        _focusItemId = widget.initialFocusItemId;
        _mode = GraphMode.focus;
      });
    }
  }

  Set<String> _directNeighbors(String centerId, List<AssetLink> links) {
    final ids = <String>{};
    for (final l in links) {
      if (l.sourceId == centerId) ids.add(l.targetId);
      if (l.targetId == centerId) ids.add(l.sourceId);
    }
    return ids;
  }

  Map<String, Offset> _computeLayout({
    required List<VaultItem> items,
    required List<AssetLink> links,
    required Size canvasSize,
  }) {
    final positions = <String, Offset>{};
    if (items.isEmpty) return positions;

    final center = Offset(canvasSize.width / 2, canvasSize.height / 2);

    if (_mode == GraphMode.focus && _focusItemId != null) {
      final focusExists = items.any((e) => e.id == _focusItemId);
      if (focusExists) {
        positions[_focusItemId!] = center;
        final hop1 = _directNeighbors(_focusItemId!, links);
        final hop1List = items.where((e) => hop1.contains(e.id)).toList();

        final hop2 = <String>{};
        for (final id in hop1) {
          hop2.addAll(_directNeighbors(id, links));
        }
        hop2.remove(_focusItemId);
        hop2.removeAll(hop1);
        final hop2List = items.where((e) => hop2.contains(e.id)).toList();

        final r1 = min(canvasSize.width, canvasSize.height) * 0.25;
        for (var i = 0; i < hop1List.length; i++) {
          final angle = -pi / 2 + (2 * pi * i / max(1, hop1List.length));
          positions[hop1List[i].id] =
              center + Offset(cos(angle) * r1, sin(angle) * r1);
        }

        final r2 = min(canvasSize.width, canvasSize.height) * 0.42;
        for (var i = 0; i < hop2List.length; i++) {
          final angle = -pi / 3 + (2 * pi * i / max(1, hop2List.length));
          positions[hop2List[i].id] =
              center + Offset(cos(angle) * r2, sin(angle) * r2);
        }
        return positions;
      }
    }

    // Global radial clustered layout by category
    final byCategory = <AssetCategory, List<VaultItem>>{};
    for (final item in items) {
      byCategory.putIfAbsent(item.category, () => <VaultItem>[]).add(item);
    }

    final categories = byCategory.keys.toList();
    final ringRadius = min(canvasSize.width, canvasSize.height) * 0.30;

    for (var cIdx = 0; cIdx < categories.length; cIdx++) {
      final cat = categories[cIdx];
      final group = byCategory[cat]!;
      final sectorAngle = -pi / 2 + (2 * pi * cIdx / max(1, categories.length));
      final clusterCenter = categories.length == 1
          ? center
          : center + Offset(cos(sectorAngle) * ringRadius, sin(sectorAngle) * ringRadius);

      if (group.length == 1) {
        positions[group.first.id] = clusterCenter;
      } else {
        final localRadius = min(135.0, 56.0 + group.length * 16.0);
        for (var i = 0; i < group.length; i++) {
          final a = sectorAngle + (2 * pi * i / group.length);
          positions[group[i].id] =
              clusterCenter + Offset(cos(a) * localRadius, sin(a) * localRadius);
        }
      }
    }

    return positions;
  }

  void _openNodeSheet(VaultItem item) {
    final ctrl = widget.controller;
    final resolvedLinks = ctrl.linksForItem(item.id);
    showModalBottomSheet<void>(
      context: context,
      showDragHandle: true,
      builder: (ctx) => Padding(
        padding: const EdgeInsets.fromLTRB(20, 4, 20, 24),
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  CircleAvatar(
                    backgroundColor:
                        item.category.accentColor.withValues(alpha: 0.18),
                    child: Icon(
                      item.category.icon,
                      color: item.category.accentColor,
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          item.title,
                          style: const TextStyle(
                            fontSize: 17,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        Text(
                          item.displaySubtitle.isEmpty
                              ? item.category.label
                              : '${item.category.label} · ${item.displaySubtitle}',
                          style: TextStyle(
                            fontSize: 12.5,
                            color: Theme.of(ctx).colorScheme.onSurfaceVariant,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 14),
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: PrismColors.indigoAccent.withValues(alpha: 0.11),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Text(
                  resolvedLinks.isEmpty
                      ? '当前暂无直接关联资产。'
                      : '若此资产变更、注销或过期，将直接影响 ${resolvedLinks.length} 个关联资产。',
                  style: const TextStyle(fontSize: 13),
                ),
              ),
              if (resolvedLinks.isNotEmpty) ...[
                const SizedBox(height: 12),
                ...resolvedLinks.map(
                  (r) => ListTile(
                    dense: true,
                    contentPadding: EdgeInsets.zero,
                    leading: Icon(
                      r.otherItem.category.icon,
                      color: r.otherItem.category.accentColor,
                    ),
                    title: Text(r.otherItem.title),
                    subtitle: Text(
                      '${r.isOutgoing ? '→' : '←'} ${r.relationLabel}'
                      '${r.link.note.isNotEmpty ? ' · ${r.link.note}' : ''}',
                    ),
                    onTap: () {
                      Navigator.of(ctx).pop();
                      setState(() {
                        _focusItemId = r.otherItem.id;
                        _mode = GraphMode.focus;
                      });
                    },
                  ),
                ),
              ],
              const SizedBox(height: 14),
              Wrap(
                spacing: 10,
                runSpacing: 8,
                children: [
                  FilledButton.icon(
                    onPressed: () {
                      Navigator.of(ctx).pop();
                      Navigator.of(context).push(
                        MaterialPageRoute(
                          builder: (_) => AssetDetailScreen(
                            controller: ctrl,
                            itemId: item.id,
                            onOpenGraphForItem: (id) {
                              setState(() {
                                _focusItemId = id;
                                _mode = GraphMode.focus;
                              });
                            },
                          ),
                        ),
                      );
                    },
                    icon: const Icon(Icons.open_in_new_rounded, size: 18),
                    label: const Text('查看详情'),
                  ),
                  FilledButton.tonalIcon(
                    onPressed: () {
                      Navigator.of(ctx).pop();
                      setState(() {
                        _focusItemId = item.id;
                        _mode = GraphMode.focus;
                      });
                    },
                    icon: const Icon(Icons.center_focus_strong_rounded,
                        size: 18),
                    label: const Text('设为焦点分析'),
                  ),
                  OutlinedButton.icon(
                    onPressed: () async {
                      Navigator.of(ctx).pop();
                      final res = await showLinkPickerDialog(
                        context,
                        controller: ctrl,
                        sourceItemId: item.id,
                        sourceTitle: item.title,
                      );
                      if (res != null) {
                        await ctrl.addLink(
                          sourceId: item.id,
                          targetId: res.targetItem.id,
                          relationType: res.relationType,
                          customLabel: res.customLabel,
                          note: res.note,
                        );
                      }
                    },
                    icon: const Icon(Icons.add_link_rounded, size: 18),
                    label: const Text('添加关联'),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final ctrl = widget.controller;
    final allItems = ctrl.activeItems;
    final allLinks = ctrl.activeLinks;
    final scheme = Theme.of(context).colorScheme;

    if (allItems.isEmpty) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(Icons.hub_outlined,
                  size: 52, color: scheme.onSurfaceVariant),
              const SizedBox(height: 12),
              const Text(
                '暂无可用于构建图谱的资产',
                style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700),
              ),
              const SizedBox(height: 6),
              Text(
                '添加账号、银行卡或 eSIM 并建立关联后，即可在此直观查看影响范围。',
                textAlign: TextAlign.center,
                style: TextStyle(color: scheme.onSurfaceVariant, fontSize: 13),
              ),
            ],
          ),
        ),
      );
    }

    // Ensure valid focus item if in focus mode
    String? effectiveFocusId = _focusItemId;
    if (_mode == GraphMode.focus &&
        (effectiveFocusId == null ||
            !allItems.any((e) => e.id == effectiveFocusId))) {
      effectiveFocusId = allItems.first.id;
    }

    const canvasSize = Size(1080, 760);
    final positions = _computeLayout(
      items: allItems,
      links: allLinks,
      canvasSize: canvasSize,
    );
    final visibleItems =
        allItems.where((item) => positions.containsKey(item.id)).toList();
    final visibleIds = visibleItems.map((e) => e.id).toSet();
    final visibleLinks = allLinks
        .where((l) =>
            visibleIds.contains(l.sourceId) && visibleIds.contains(l.targetId))
        .toList();

    final focusNeighbors = effectiveFocusId != null
        ? _directNeighbors(effectiveFocusId, allLinks)
        : <String>{};

    return Column(
      children: [
        // Top Controls
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 10, 16, 8),
          child: Wrap(
            spacing: 10,
            runSpacing: 8,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              SegmentedButton<GraphMode>(
                segments: const [
                  ButtonSegment(
                    value: GraphMode.global,
                    icon: Icon(Icons.public_rounded, size: 17),
                    label: Text('全局脉络'),
                  ),
                  ButtonSegment(
                    value: GraphMode.focus,
                    icon: Icon(Icons.center_focus_strong_rounded, size: 17),
                    label: Text('焦点影响分析'),
                  ),
                ],
                selected: {_mode},
                onSelectionChanged: (sel) {
                  setState(() {
                    _mode = sel.first;
                    if (_mode == GraphMode.focus && _focusItemId == null) {
                      _focusItemId = allItems.first.id;
                    }
                  });
                },
              ),
              if (_mode == GraphMode.focus)
                ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 260),
                  child: DropdownButtonFormField<String>(
                    initialValue: effectiveFocusId,
                    isDense: true,
                    decoration: const InputDecoration(
                      labelText: '焦点资产',
                      contentPadding:
                          EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                    ),
                    items: allItems
                        .map((item) => DropdownMenuItem(
                              value: item.id,
                              child: Text(
                                item.title,
                                overflow: TextOverflow.ellipsis,
                              ),
                            ))
                        .toList(),
                    onChanged: (v) => setState(() => _focusItemId = v),
                  ),
                ),
            ],
          ),
        ),

        if (_mode == GraphMode.focus && effectiveFocusId != null) ...[
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: Builder(builder: (_) {
              final focusItem =
                  allItems.firstWhere((e) => e.id == effectiveFocusId);
              return Container(
                width: double.infinity,
                padding:
                    const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                decoration: BoxDecoration(
                  color: focusItem.category.accentColor.withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(
                    color:
                        focusItem.category.accentColor.withValues(alpha: 0.35),
                  ),
                ),
                child: Text(
                  '影响半径：若「${focusItem.title}」发生变更或过期，将直接影响 ${focusNeighbors.length} 个一级关联资产（支持双指缩放与拖动查看，点击节点看详情）。',
                  style: const TextStyle(fontSize: 12.5),
                ),
              );
            }),
          ),
          const SizedBox(height: 6),
        ],

        // Interactive Graph Viewport
        Expanded(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(12, 4, 12, 12),
            child: ClipRRect(
              borderRadius: BorderRadius.circular(18),
              child: Container(
                decoration: BoxDecoration(
                  color: scheme.surface,
                  border: Border.all(color: scheme.outline),
                  borderRadius: BorderRadius.circular(18),
                ),
                child: InteractiveViewer(
                  constrained: false,
                  boundaryMargin: const EdgeInsets.all(260),
                  minScale: 0.4,
                  maxScale: 2.2,
                  child: SizedBox(
                    width: canvasSize.width,
                    height: canvasSize.height,
                    child: Stack(
                      children: [
                        CustomPaint(
                          size: canvasSize,
                          painter: _GraphEdgePainter(
                            links: visibleLinks,
                            positions: positions,
                            focusItemId: _mode == GraphMode.focus
                                ? effectiveFocusId
                                : null,
                            lineColor: scheme.outline,
                            labelColor: scheme.onSurfaceVariant,
                            bgColor: scheme.surface,
                          ),
                        ),
                        ...visibleItems.map((item) {
                          final pos = positions[item.id]!;
                          final isFocus = _mode == GraphMode.focus &&
                              item.id == effectiveFocusId;
                          return Positioned(
                            left: pos.dx - 74,
                            top: pos.dy - 30,
                            child: _GraphNodeChip(
                              item: item,
                              isFocus: isFocus,
                              linkCount: ctrl.linkCountForItem(item.id),
                              onTap: () => _openNodeSheet(item),
                            ),
                          );
                        }),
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

class _GraphNodeChip extends StatelessWidget {
  final VaultItem item;
  final bool isFocus;
  final int linkCount;
  final VoidCallback onTap;

  const _GraphNodeChip({
    required this.item,
    required this.isFocus,
    required this.linkCount,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final accent = item.category.accentColor;

    return Material(
      color: isFocus ? accent.withValues(alpha: 0.22) : scheme.surfaceContainerHighest,
      elevation: isFocus ? 6 : 2,
      borderRadius: BorderRadius.circular(16),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(16),
        child: Container(
          width: 148,
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(16),
            border: Border.all(
              color: isFocus ? accent : accent.withValues(alpha: 0.45),
              width: isFocus ? 2 : 1.1,
            ),
          ),
          child: Row(
            children: [
              Container(
                width: 30,
                height: 30,
                decoration: BoxDecoration(
                  color: accent.withValues(alpha: 0.18),
                  borderRadius: BorderRadius.circular(9),
                ),
                child: Icon(item.category.icon, color: accent, size: 17),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      item.title,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontSize: 12.5,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    Text(
                      '${item.category.shortLabel} · $linkCount 关联',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: 10.5,
                        color: scheme.onSurfaceVariant,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _GraphEdgePainter extends CustomPainter {
  final List<AssetLink> links;
  final Map<String, Offset> positions;
  final String? focusItemId;
  final Color lineColor;
  final Color labelColor;
  final Color bgColor;

  const _GraphEdgePainter({
    required this.links,
    required this.positions,
    required this.focusItemId,
    required this.lineColor,
    required this.labelColor,
    required this.bgColor,
  });

  @override
  void paint(Canvas canvas, Size size) {
    // Subtle dot grid background
    final dotPaint = Paint()
      ..color = lineColor.withValues(alpha: 0.35);
    for (double x = 24; x < size.width; x += 36) {
      for (double y = 24; y < size.height; y += 36) {
        canvas.drawCircle(Offset(x, y), 1.1, dotPaint);
      }
    }

    for (var i = 0; i < links.length; i++) {
      final link = links[i];
      final start = positions[link.sourceId];
      final end = positions[link.targetId];
      if (start == null || end == null) continue;

      final isHighlighted = focusItemId != null &&
          (link.sourceId == focusItemId || link.targetId == focusItemId);

      final paint = Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = isHighlighted ? 2.2 : 1.4
        ..color = isHighlighted
            ? PrismColors.cyanAccent.withValues(alpha: 0.85)
            : lineColor.withValues(alpha: 0.9);

      final mid = Offset((start.dx + end.dx) / 2, (start.dy + end.dy) / 2);
      final dx = end.dx - start.dx;
      final dy = end.dy - start.dy;
      final normal = Offset(-dy, dx);
      final dist = normal.distance;
      final curveOffset = dist > 0
          ? Offset(normal.dx / dist * 18, normal.dy / dist * 18)
          : Offset.zero;
      final ctrlPoint = mid + curveOffset;

      final path = Path()
        ..moveTo(start.dx, start.dy)
        ..quadraticBezierTo(ctrlPoint.dx, ctrlPoint.dy, end.dx, end.dy);
      canvas.drawPath(path, paint);

      // Edge label at quadratic curve midpoint (t=0.5)
      final labelPoint = Offset(
        0.25 * start.dx + 0.5 * ctrlPoint.dx + 0.25 * end.dx,
        0.25 * start.dy + 0.5 * ctrlPoint.dy + 0.25 * end.dy,
      );
      final labelText = link.labelFor(link.sourceId);
      final tp = TextPainter(
        text: TextSpan(
          text: labelText,
          style: TextStyle(
            fontSize: 10.5,
            fontWeight: isHighlighted ? FontWeight.w700 : FontWeight.w500,
            color: isHighlighted ? PrismColors.cyanAccent : labelColor,
          ),
        ),
        textDirection: TextDirection.ltr,
      )..layout(maxWidth: 110);

      final pillRect = RRect.fromRectAndRadius(
        Rect.fromCenter(
          center: labelPoint,
          width: tp.width + 10,
          height: tp.height + 4,
        ),
        const Radius.circular(6),
      );
      canvas.drawRRect(pillRect, Paint()..color = bgColor.withValues(alpha: 0.92));
      tp.paint(
        canvas,
        Offset(labelPoint.dx - tp.width / 2, labelPoint.dy - tp.height / 2),
      );
    }
  }

  @override
  bool shouldRepaint(covariant _GraphEdgePainter oldDelegate) => true;
}

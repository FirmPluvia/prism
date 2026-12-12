import 'dart:math';

import 'package:material_ui/material_ui.dart';
import 'package:prism_ui/prism_ui.dart' as pui;

import '../../core/constants/app_theme.dart';
import '../../core/models/asset_category.dart';
import '../../core/models/asset_link.dart';
import '../../core/models/vault_item.dart';
import '../../core/state/vault_controller.dart';
import '../../widgets/asset_avatar.dart';
import '../../widgets/cartoon_theme_decor.dart';
import '../../widgets/prism_glass_surface.dart';
import '../vault/asset_detail_screen.dart';
import '../vault/link_picker_dialog.dart';

enum GraphMode { global, focus }

class GraphScreen extends StatefulWidget {
  final VaultController controller;
  final String? initialFocusItemId;
  final double topInset;
  final double bottomInset;

  const GraphScreen({
    super.key,
    required this.controller,
    this.initialFocusItemId,
    this.topInset = 0,
    this.bottomInset = 12,
  });

  @override
  State<GraphScreen> createState() => _GraphScreenState();
}

class _GraphScreenState extends State<GraphScreen> {
  static const Size _canvasSize = Size(1240, 880);
  static const double _nodeWidth = 164.0;
  static const double _nodeHeight = 62.0;

  final TransformationController _transformCtrl = TransformationController();

  GraphMode _mode = GraphMode.global;
  String? _focusItemId;
  bool _showLabels = true;
  Size? _viewportSize;
  String _lastFittedSignature = '';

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
        _lastFittedSignature = '';
      });
    }
  }

  @override
  void dispose() {
    _transformCtrl.dispose();
    super.dispose();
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
  }) {
    final positions = <String, Offset>{};
    if (items.isEmpty) return positions;

    final center = Offset(_canvasSize.width / 2, _canvasSize.height / 2);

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

        final r1 = max(210.0, hop1List.length * 30.0).clamp(210.0, 270.0);
        for (var i = 0; i < hop1List.length; i++) {
          final angle = -pi / 2 + (2 * pi * i / max(1, hop1List.length));
          positions[hop1List[i].id] =
              center + Offset(cos(angle) * r1, sin(angle) * r1);
        }

        final r2 = max(360.0, r1 + 145.0).clamp(350.0, 400.0);
        for (var i = 0; i < hop2List.length; i++) {
          final angle = -pi / 3 + (2 * pi * i / max(1, hop2List.length));
          positions[hop2List[i].id] =
              center + Offset(cos(angle) * r2, sin(angle) * r2);
        }
        _separateCollisions(positions, fixedId: _focusItemId);
        return positions;
      }
    }

    // Global mode: deterministic cluster seeding + spring-repulsion + AABB separation
    final byCategory = <AssetCategory, List<VaultItem>>{};
    for (final item in items) {
      byCategory.putIfAbsent(item.category, () => <VaultItem>[]).add(item);
    }

    final categories = byCategory.keys.toList();
    final ringRadius = min(_canvasSize.width, _canvasSize.height) * 0.28;

    for (var cIdx = 0; cIdx < categories.length; cIdx++) {
      final cat = categories[cIdx];
      final group = byCategory[cat]!;
      final sectorAngle =
          -pi / 2 + (2 * pi * cIdx / max(1, categories.length));
      final clusterCenter = categories.length == 1
          ? center
          : center +
              Offset(
                cos(sectorAngle) * ringRadius,
                sin(sectorAngle) * ringRadius,
              );

      if (group.length == 1) {
        positions[group.first.id] = clusterCenter;
      } else {
        final localRadius = min(155.0, 72.0 + group.length * 18.0);
        for (var i = 0; i < group.length; i++) {
          final a = sectorAngle + (2 * pi * i / group.length);
          positions[group[i].id] =
              clusterCenter + Offset(cos(a) * localRadius, sin(a) * localRadius);
        }
      }
    }

    // Gentle force-directed refinement to pull connected nodes closer & eliminate overlaps
    final ids = positions.keys.toList();
    for (var iter = 0; iter < 80; iter++) {
      final disp = <String, Offset>{for (final id in ids) id: Offset.zero};

      for (var i = 0; i < ids.length; i++) {
        for (var j = i + 1; j < ids.length; j++) {
          final a = ids[i];
          final b = ids[j];
          final delta = positions[a]! - positions[b]!;
          final dist = max(24.0, delta.distance);
          if (dist < 260) {
            final force = (260 - dist) * 0.09;
            final push = Offset(delta.dx / dist * force, delta.dy / dist * force);
            disp[a] = disp[a]! + push;
            disp[b] = disp[b]! - push;
          }
        }
      }

      for (final link in links) {
        final pA = positions[link.sourceId];
        final pB = positions[link.targetId];
        if (pA == null || pB == null) continue;
        final delta = pB - pA;
        final dist = max(1.0, delta.distance);
        const ideal = 215.0;
        final pull = (dist - ideal) * 0.04;
        final step = Offset(delta.dx / dist * pull, delta.dy / dist * pull);
        disp[link.sourceId] = disp[link.sourceId]! + step;
        disp[link.targetId] = disp[link.targetId]! - step;
      }

      for (final id in ids) {
        final toCenter = center - positions[id]!;
        final next = positions[id]! + disp[id]! + toCenter * 0.015;
        positions[id] = Offset(
          next.dx.clamp(120.0, _canvasSize.width - 120.0),
          next.dy.clamp(70.0, _canvasSize.height - 70.0),
        );
      }
    }

    _separateCollisions(positions);
    return positions;
  }

  void _separateCollisions(
    Map<String, Offset> positions, {
    String? fixedId,
  }) {
    final ids = positions.keys.toList();
    const minDx = _nodeWidth + 28.0;
    const minDy = _nodeHeight + 30.0;

    for (var pass = 0; pass < 36; pass++) {
      var moved = false;
      for (var i = 0; i < ids.length; i++) {
        for (var j = i + 1; j < ids.length; j++) {
          final a = ids[i];
          final b = ids[j];
          final pa = positions[a]!;
          final pb = positions[b]!;
          final dx = pa.dx - pb.dx;
          final dy = pa.dy - pb.dy;

          final overlapX = minDx - dx.abs();
          final overlapY = minDy - dy.abs();

          if (overlapX > 0 && overlapY > 0) {
            moved = true;
            Offset shift;
            if (overlapX < overlapY) {
              final dir = dx >= 0 ? 1.0 : -1.0;
              shift = Offset(dir * (overlapX / 2 + 1), 0);
            } else {
              final dir = dy >= 0 ? 1.0 : -1.0;
              shift = Offset(0, dir * (overlapY / 2 + 1));
            }

            if (a == fixedId) {
              positions[b] = _clampToCanvas(pb - shift * 2);
            } else if (b == fixedId) {
              positions[a] = _clampToCanvas(pa + shift * 2);
            } else {
              positions[a] = _clampToCanvas(pa + shift);
              positions[b] = _clampToCanvas(pb - shift);
            }
          }
        }
      }
      if (!moved) break;
    }
  }

  Offset _clampToCanvas(Offset p) {
    return Offset(
      p.dx.clamp(110.0, _canvasSize.width - 110.0),
      p.dy.clamp(65.0, _canvasSize.height - 65.0),
    );
  }

  void _fitToViewport(Map<String, Offset> positions, Size viewport) {
    if (positions.isEmpty || viewport.width <= 0 || viewport.height <= 0) {
      return;
    }

    var minX = double.infinity;
    var minY = double.infinity;
    var maxX = -double.infinity;
    var maxY = -double.infinity;

    for (final pos in positions.values) {
      minX = min(minX, pos.dx - _nodeWidth / 2);
      maxX = max(maxX, pos.dx + _nodeWidth / 2);
      minY = min(minY, pos.dy - _nodeHeight / 2);
      maxY = max(maxY, pos.dy + _nodeHeight / 2);
    }

    const pad = 42.0;
    minX -= pad;
    minY -= pad;
    maxX += pad;
    maxY += pad;

    final contentW = max(1.0, maxX - minX);
    final contentH = max(1.0, maxY - minY);
    final usableHeight = max(120.0, viewport.height - widget.bottomInset);
    final scale = min(viewport.width / contentW, usableHeight / contentH)
        .clamp(0.42, 1.15);

    final tx = (viewport.width - contentW * scale) / 2 - minX * scale;
    final ty = (usableHeight - contentH * scale) / 2 - minY * scale;

    _transformCtrl.value = Matrix4(
      scale,
      0,
      0,
      0,
      0,
      scale,
      0,
      0,
      0,
      0,
      1,
      0,
      tx,
      ty,
      0,
      1,
    );
  }

  void _zoomBy(double factor) {
    final viewport = _viewportSize;
    if (viewport == null) return;
    final mat = _transformCtrl.value;
    final currentScale = mat.getMaxScaleOnAxis();
    final nextScale = (currentScale * factor).clamp(0.38, 2.3);
    if ((nextScale - currentScale).abs() < 0.001) return;

    final curTx = mat.storage[12];
    final curTy = mat.storage[13];
    final cx = viewport.width / 2;
    final cy = viewport.height / 2;
    final ratio = nextScale / currentScale;

    final nextTx = cx - (cx - curTx) * ratio;
    final nextTy = cy - (cy - curTy) * ratio;

    _transformCtrl.value = Matrix4(
      nextScale,
      0,
      0,
      0,
      0,
      nextScale,
      0,
      0,
      0,
      0,
      1,
      0,
      nextTx,
      nextTy,
      0,
      1,
    );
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
                  AssetAvatar(item: item, size: 46, borderRadius: 13),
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
                  color: Theme.of(ctx)
                      .colorScheme
                      .primary
                      .withValues(alpha: 0.08),
                  borderRadius: BorderRadius.circular(14),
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
                    leading: AssetAvatar(
                      item: r.otherItem,
                      size: 36,
                      borderRadius: 10,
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
                        _lastFittedSignature = '';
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
                                _lastFittedSignature = '';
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
                        _lastFittedSignature = '';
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
    final isDark = Theme.of(context).brightness == Brightness.dark;

    if (allItems.isEmpty) {
      return Center(
        child: Padding(
          padding: EdgeInsets.fromLTRB(
            24,
            widget.topInset + 24,
            24,
            widget.bottomInset + 24,
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              if (ctrl.prefs.themePreset.isCartoon)
                CartoonMascotBadge(preset: ctrl.prefs.themePreset, size: 68)
              else
                Icon(Icons.hub_outlined,
                    size: 52, color: scheme.onSurfaceVariant),
              const SizedBox(height: 12),
              const Text(
                '暂无可用于构建图谱的资产',
                style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700),
              ),
              const SizedBox(height: 6),
              Text(
                '添加账号、银行卡或 SIM 卡并建立关联后，即可在此直观查看影响范围。',
                textAlign: TextAlign.center,
                style: TextStyle(color: scheme.onSurfaceVariant, fontSize: 13),
              ),
            ],
          ),
        ),
      );
    }

    String? effectiveFocusId = _focusItemId;
    if (_mode == GraphMode.focus &&
        (effectiveFocusId == null ||
            !allItems.any((e) => e.id == effectiveFocusId))) {
      effectiveFocusId = allItems.first.id;
    }

    final positions = _computeLayout(items: allItems, links: allLinks);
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
        // Top aligned controls bar
        Padding(
          padding: EdgeInsets.fromLTRB(16, widget.topInset + 8, 16, 8),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              Expanded(
                child: pui.SegmentedControl<GraphMode>(
                  segments: const [
                    (GraphMode.global, '全局脉络'),
                    (GraphMode.focus, '焦点分析'),
                  ],
                  value: _mode,
                  onChanged: (mode) {
                    setState(() {
                      _mode = mode;
                      if (_mode == GraphMode.focus && _focusItemId == null) {
                        _focusItemId = allItems.first.id;
                      }
                      _lastFittedSignature = '';
                    });
                  },
                ),
              ),
              const SizedBox(width: 10),
              _RelationLabelToggle(
                showLabels: _showLabels,
                onTap: () => setState(() => _showLabels = !_showLabels),
              ),
            ],
          ),
        ),

        // Legend & Impact summary bar
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
          child: _mode == GraphMode.focus && effectiveFocusId != null
              ? Builder(builder: (_) {
                  final focusItem =
                      allItems.firstWhere((e) => e.id == effectiveFocusId);
                  return Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      DropdownButtonFormField<String>(
                        initialValue: effectiveFocusId,
                        isDense: true,
                        decoration: const InputDecoration(
                          labelText: '焦点资产',
                          contentPadding: EdgeInsets.symmetric(
                            horizontal: 14,
                            vertical: 10,
                          ),
                        ),
                        items: allItems
                            .map(
                              (item) => DropdownMenuItem(
                                value: item.id,
                                child: Text(
                                  item.title,
                                  overflow: TextOverflow.ellipsis,
                                ),
                              ),
                            )
                            .toList(),
                        onChanged: (v) => setState(() {
                          _focusItemId = v;
                          _lastFittedSignature = '';
                        }),
                      ),
                      const SizedBox(height: 8),
                      Container(
                        width: double.infinity,
                        padding: const EdgeInsets.symmetric(
                          horizontal: 14,
                          vertical: 9,
                        ),
                        decoration: ShapeDecoration(
                          color: focusItem.category.accentColor
                              .withValues(alpha: 0.1),
                          shape: RoundedSuperellipseBorder(
                            borderRadius: BorderRadius.circular(14),
                            side: BorderSide(
                              color: focusItem.category.accentColor
                                  .withValues(alpha: 0.28),
                            ),
                          ),
                        ),
                        child: Text(
                          '影响半径：若「${focusItem.title}」发生变更或过期，将直接影响 ${focusNeighbors.length} 个一级关联资产（支持拖动与双指缩放）',
                          style: const TextStyle(fontSize: 12.5),
                        ),
                      ),
                    ],
                  );
                })
              : Row(
                  children: [
                    Expanded(
                      child: SingleChildScrollView(
                        scrollDirection: Axis.horizontal,
                        child: Row(
                          children: [
                            ...AssetCategory.values.map(
                              (cat) => Padding(
                                padding: const EdgeInsets.only(right: 12),
                                child: Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    Container(
                                      width: 8,
                                      height: 8,
                                      decoration: BoxDecoration(
                                        color: cat.accentColor,
                                        shape: BoxShape.circle,
                                      ),
                                    ),
                                    const SizedBox(width: 5),
                                    Text(
                                      cat.shortLabel,
                                      style: TextStyle(
                                        fontSize: 11.5,
                                        color: scheme.onSurfaceVariant,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 4,
                      ),
                      decoration: ShapeDecoration(
                        color: scheme.surfaceContainerHighest,
                        shape: RoundedSuperellipseBorder(
                          borderRadius: BorderRadius.circular(10),
                        ),
                      ),
                      child: Text(
                        '${allItems.length} 资产 · ${allLinks.length} 关联',
                        style: TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.w600,
                          color: scheme.onSurfaceVariant,
                        ),
                      ),
                    ),
                  ],
                ),
        ),

        // Interactive Graph Viewport
        Expanded(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(12, 0, 12, 0),
            child: ClipRRect(
              borderRadius: BorderRadius.circular(24),
              child: Container(
                decoration: ShapeDecoration(
                  color: isDark
                      ? PrismColors.obsidianSurface
                      : const Color(0xFFFFFFFF),
                  shape: RoundedSuperellipseBorder(
                    borderRadius: BorderRadius.circular(24),
                    side: BorderSide(color: scheme.outline),
                  ),
                ),
                child: LayoutBuilder(
                  builder: (context, constraints) {
                    final viewport = Size(
                      constraints.maxWidth,
                      constraints.maxHeight,
                    );
                    _viewportSize = viewport;
                    final signature =
                        '${_mode.name}|${effectiveFocusId ?? ''}|${visibleItems.length}|${visibleLinks.length}|${viewport.width.round()}x${viewport.height.round()}|${widget.bottomInset.round()}';
                    if (_lastFittedSignature != signature) {
                      _lastFittedSignature = signature;
                      WidgetsBinding.instance.addPostFrameCallback((_) {
                        if (mounted) {
                          _fitToViewport(positions, viewport);
                        }
                      });
                    }

                    return Stack(
                      children: [
                        InteractiveViewer(
                          transformationController: _transformCtrl,
                          constrained: false,
                          boundaryMargin: const EdgeInsets.all(320),
                          minScale: 0.35,
                          maxScale: 2.4,
                          child: SizedBox(
                            width: _canvasSize.width,
                            height: _canvasSize.height,
                            child: Stack(
                              children: [
                                CustomPaint(
                                  size: _canvasSize,
                                  painter: _GraphEdgePainter(
                                    links: visibleLinks,
                                    positions: positions,
                                    focusItemId: _mode == GraphMode.focus
                                        ? effectiveFocusId
                                        : null,
                                    showLabels: _showLabels,
                                    nodeWidth: _nodeWidth,
                                    nodeHeight: _nodeHeight,
                                    isDark: isDark,
                                    scheme: scheme,
                                  ),
                                ),
                                ...visibleItems.map((item) {
                                  final pos = positions[item.id]!;
                                  final isFocus = _mode == GraphMode.focus &&
                                      item.id == effectiveFocusId;
                                  final isNeighbor = _mode == GraphMode.focus &&
                                      focusNeighbors.contains(item.id);
                                  return Positioned(
                                    left: pos.dx - _nodeWidth / 2,
                                    top: pos.dy - _nodeHeight / 2,
                                    child: _GraphNodeChip(
                                      item: item,
                                      width: _nodeWidth,
                                      height: _nodeHeight,
                                      isFocus: isFocus,
                                      isNeighbor: isNeighbor,
                                      linkCount: ctrl.linkCountForItem(item.id),
                                      onTap: () => _openNodeSheet(item),
                                    ),
                                  );
                                }),
                              ],
                            ),
                          ),
                        ),

                        // Floating Liquid Glass zoom & center controls
                        Positioned(
                          right: 14,
                          bottom: widget.bottomInset + 14,
                          child: PrismGlassSurface(
                            variant: PrismGlassVariant.pill,
                            elevated: true,
                            child: Material(
                              type: MaterialType.transparency,
                              child: Padding(
                                padding:
                                    const EdgeInsets.symmetric(horizontal: 4),
                                child: Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    IconButton(
                                      tooltip: '缩小',
                                      visualDensity: VisualDensity.compact,
                                      onPressed: () => _zoomBy(0.82),
                                      icon: const Icon(
                                        Icons.remove_rounded,
                                        size: 20,
                                      ),
                                    ),
                                    IconButton(
                                      tooltip: '居中适应视图',
                                      visualDensity: VisualDensity.compact,
                                      onPressed: () =>
                                          _fitToViewport(positions, viewport),
                                      icon: const Icon(
                                        Icons.fit_screen_rounded,
                                        size: 19,
                                      ),
                                    ),
                                    IconButton(
                                      tooltip: '放大',
                                      visualDensity: VisualDensity.compact,
                                      onPressed: () => _zoomBy(1.22),
                                      icon: const Icon(
                                        Icons.add_rounded,
                                        size: 20,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ),
                          ),
                        ),
                      ],
                    );
                  },
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }
}

class _RelationLabelToggle extends StatelessWidget {
  final bool showLabels;
  final VoidCallback onTap;

  const _RelationLabelToggle({
    required this.showLabels,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final shape = RoundedSuperellipseBorder(
      borderRadius: BorderRadius.circular(22),
      side: BorderSide(
        color: showLabels
            ? scheme.primary.withValues(alpha: isDark ? 0.55 : 0.35)
            : scheme.outline,
        width: 1,
      ),
    );
    final bgColor = showLabels
        ? scheme.primary.withValues(alpha: isDark ? 0.22 : 0.11)
        : (isDark ? PrismColors.obsidianCard : Colors.white);
    final fgColor = showLabels ? scheme.primary : scheme.onSurfaceVariant;

    return Tooltip(
      message: showLabels ? '隐藏连线关系文字' : '显示连线关系文字',
      child: Material(
        color: bgColor,
        shape: shape,
        child: InkWell(
          customBorder: shape,
          onTap: onTap,
          child: SizedBox(
            height: 44,
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 14),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(
                    showLabels
                        ? Icons.label_rounded
                        : Icons.label_off_outlined,
                    size: 17,
                    color: fgColor,
                  ),
                  const SizedBox(width: 5),
                  Text(
                    '关系标签',
                    style: TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w600,
                      color: fgColor,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _GraphNodeChip extends StatelessWidget {
  final VaultItem item;
  final double width;
  final double height;
  final bool isFocus;
  final bool isNeighbor;
  final int linkCount;
  final VoidCallback onTap;

  const _GraphNodeChip({
    required this.item,
    required this.width,
    required this.height,
    required this.isFocus,
    required this.isNeighbor,
    required this.linkCount,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final accent = item.category.accentColor;
    final isDark = Theme.of(context).brightness == Brightness.dark;

    final Color bgColor;
    if (isFocus) {
      bgColor = accent.withValues(alpha: isDark ? 0.24 : 0.12);
    } else if (isNeighbor) {
      bgColor = isDark ? PrismColors.obsidianCard : const Color(0xFFF8FAFC);
    } else {
      bgColor = isDark ? PrismColors.obsidianCard : Colors.white;
    }

    final shape = RoundedSuperellipseBorder(
      borderRadius: BorderRadius.circular(18),
      side: BorderSide(
        color: isFocus
            ? accent
            : (isNeighbor ? accent.withValues(alpha: 0.55) : scheme.outline),
        width: isFocus ? 2 : 1,
      ),
    );

    return Material(
      color: bgColor,
      elevation: isFocus ? 5 : 1.5,
      shadowColor: accent.withValues(alpha: isFocus ? 0.24 : 0.10),
      shape: shape,
      child: InkWell(
        customBorder: shape,
        onTap: onTap,
        child: SizedBox(
          width: width,
          height: height,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
            child: Row(
              children: [
                AssetAvatar(item: item, size: 34, borderRadius: 11),
                const SizedBox(width: 9),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisAlignment: MainAxisAlignment.center,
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
                      const SizedBox(height: 1),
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
      ),
    );
  }
}

class _GraphEdgePainter extends CustomPainter {
  final List<AssetLink> links;
  final Map<String, Offset> positions;
  final String? focusItemId;
  final bool showLabels;
  final double nodeWidth;
  final double nodeHeight;
  final bool isDark;
  final ColorScheme scheme;

  const _GraphEdgePainter({
    required this.links,
    required this.positions,
    required this.focusItemId,
    required this.showLabels,
    required this.nodeWidth,
    required this.nodeHeight,
    required this.isDark,
    required this.scheme,
  });

  Offset _boxBorderPoint(Offset center, Offset toward) {
    final dx = toward.dx - center.dx;
    final dy = toward.dy - center.dy;
    if (dx.abs() < 1e-4 && dy.abs() < 1e-4) return center;
    final hw = nodeWidth / 2 + 2;
    final hh = nodeHeight / 2 + 2;
    final tx = dx.abs() > 1e-4 ? hw / dx.abs() : double.infinity;
    final ty = dy.abs() > 1e-4 ? hh / dy.abs() : double.infinity;
    final t = min(tx, ty);
    return center + Offset(dx * t, dy * t);
  }

  @override
  void paint(Canvas canvas, Size size) {
    // Clean subtle dot matrix background
    final dotPaint = Paint()
      ..color = scheme.outline.withValues(alpha: isDark ? 0.38 : 0.65);
    for (double x = 28; x < size.width; x += 28) {
      for (double y = 28; y < size.height; y += 28) {
        canvas.drawCircle(Offset(x, y), 1.0, dotPaint);
      }
    }

    // Concentric guide rings in focus mode
    if (focusItemId != null && positions.containsKey(focusItemId)) {
      final c = positions[focusItemId]!;
      final ringPaint = Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.0
        ..color = scheme.primary.withValues(alpha: 0.14);
      canvas.drawCircle(c, 225, ringPaint);
      canvas.drawCircle(c, 370, ringPaint);
    }

    final pairCounts = <String, int>{};
    for (final link in links) {
      final a = link.sourceId.compareTo(link.targetId) <= 0
          ? link.sourceId
          : link.targetId;
      final b = link.sourceId.compareTo(link.targetId) <= 0
          ? link.targetId
          : link.sourceId;
      final key = '$a::$b';
      pairCounts[key] = (pairCounts[key] ?? 0) + 1;
    }
    final pairSeen = <String, int>{};

    for (final link in links) {
      final rawStart = positions[link.sourceId];
      final rawEnd = positions[link.targetId];
      if (rawStart == null || rawEnd == null) continue;

      final a = link.sourceId.compareTo(link.targetId) <= 0
          ? link.sourceId
          : link.targetId;
      final b = link.sourceId.compareTo(link.targetId) <= 0
          ? link.targetId
          : link.sourceId;
      final key = '$a::$b';
      final totalForPair = pairCounts[key] ?? 1;
      final idxInPair = pairSeen[key] ?? 0;
      pairSeen[key] = idxInPair + 1;

      final isHighlighted = focusItemId != null &&
          (link.sourceId == focusItemId || link.targetId == focusItemId);
      final isDimmed = focusItemId != null && !isHighlighted;

      final edgeColor = isHighlighted
          ? scheme.primary
          : (isDark
              ? const Color(0xFF475569)
              : const Color(0xFFCBD5E1));

      final paint = Paint()
        ..style = PaintingStyle.stroke
        ..strokeCap = StrokeCap.round
        ..strokeWidth = isHighlighted ? 2.2 : 1.5
        ..color = edgeColor.withValues(alpha: isDimmed ? 0.35 : 0.95);

      final start = _boxBorderPoint(rawStart, rawEnd);
      final end = _boxBorderPoint(rawEnd, rawStart);

      final mid = Offset((start.dx + end.dx) / 2, (start.dy + end.dy) / 2);
      final dx = end.dx - start.dx;
      final dy = end.dy - start.dy;
      final normal = Offset(-dy, dx);
      final dist = normal.distance;

      final curvature = totalForPair == 1
          ? 20.0
          : (idxInPair - (totalForPair - 1) / 2.0) * 44.0 + 14.0;
      final curveOffset = dist > 0
          ? Offset(normal.dx / dist * curvature, normal.dy / dist * curvature)
          : Offset.zero;
      final ctrlPoint = mid + curveOffset;

      final path = Path()
        ..moveTo(start.dx, start.dy)
        ..quadraticBezierTo(ctrlPoint.dx, ctrlPoint.dy, end.dx, end.dy);
      canvas.drawPath(path, paint);

      final tangent = end - ctrlPoint;
      if (tangent.distance > 1) {
        final angle = atan2(tangent.dy, tangent.dx);
        const arrowLen = 8.5;
        const arrowHalfAngle = 0.42;
        final p1 = end -
            Offset(
              cos(angle - arrowHalfAngle) * arrowLen,
              sin(angle - arrowHalfAngle) * arrowLen,
            );
        final p2 = end -
            Offset(
              cos(angle + arrowHalfAngle) * arrowLen,
              sin(angle + arrowHalfAngle) * arrowLen,
            );
        final arrowPath = Path()
          ..moveTo(end.dx, end.dy)
          ..lineTo(p1.dx, p1.dy)
          ..lineTo(p2.dx, p2.dy)
          ..close();
        canvas.drawPath(
          arrowPath,
          Paint()
            ..color = paint.color
            ..style = PaintingStyle.fill,
        );
      }

      if (showLabels && !isDimmed) {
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
              color: isHighlighted ? scheme.primary : scheme.onSurfaceVariant,
            ),
          ),
          textDirection: TextDirection.ltr,
        )..layout(maxWidth: 112);

        final pillRect = RRect.fromRectAndRadius(
          Rect.fromCenter(
            center: labelPoint,
            width: tp.width + 12,
            height: tp.height + 5,
          ),
          const Radius.circular(8),
        );
        canvas.drawRRect(
          pillRect,
          Paint()
            ..color = isDark
                ? PrismColors.obsidianCard.withValues(alpha: 0.95)
                : Colors.white.withValues(alpha: 0.96),
        );
        canvas.drawRRect(
          pillRect,
          Paint()
            ..style = PaintingStyle.stroke
            ..strokeWidth = 0.8
            ..color = isHighlighted
                ? scheme.primary.withValues(alpha: 0.45)
                : scheme.outline,
        );
        tp.paint(
          canvas,
          Offset(labelPoint.dx - tp.width / 2, labelPoint.dy - tp.height / 2),
        );
      }
    }
  }

  @override
  bool shouldRepaint(covariant _GraphEdgePainter oldDelegate) => true;
}

import 'dart:math';

import '../models/asset_link.dart';
import '../models/vault_document.dart';
import '../models/vault_item.dart';

class VaultMergeResult {
  final VaultDocument mergedDocument;
  final int addedItems;
  final int updatedItems;
  final int addedLinks;
  final int updatedLinks;

  const VaultMergeResult({
    required this.mergedDocument,
    required this.addedItems,
    required this.updatedItems,
    required this.addedLinks,
    required this.updatedLinks,
  });

  String get summary {
    if (addedItems == 0 &&
        updatedItems == 0 &&
        addedLinks == 0 &&
        updatedLinks == 0) {
      return '双向比对完成，已是最新状态';
    }
    final parts = <String>[];
    if (addedItems > 0) parts.add('新增 $addedItems 项资产');
    if (updatedItems > 0) parts.add('更新 $updatedItems 项资产');
    if (addedLinks > 0) parts.add('新增 $addedLinks 条关联');
    if (updatedLinks > 0) parts.add('更新 $updatedLinks 条关联');
    return '合并完成：${parts.join('，')}';
  }
}

class VaultMerger {
  static VaultMergeResult merge(VaultDocument local, VaultDocument remote) {
    final itemMap = <String, VaultItem>{
      for (final item in local.items) item.id: item,
    };

    var addedItems = 0;
    var updatedItems = 0;

    for (final remoteItem in remote.items) {
      final localItem = itemMap[remoteItem.id];
      if (localItem == null) {
        itemMap[remoteItem.id] = remoteItem;
        if (!remoteItem.isDeleted) addedItems++;
      } else if (remoteItem.updatedAt.isAfter(localItem.updatedAt)) {
        itemMap[remoteItem.id] = remoteItem;
        updatedItems++;
      }
    }

    final linkMap = <String, AssetLink>{
      for (final link in local.links) link.id: link,
    };

    var addedLinks = 0;
    var updatedLinks = 0;

    for (final remoteLink in remote.links) {
      final localLink = linkMap[remoteLink.id];
      if (localLink == null) {
        linkMap[remoteLink.id] = remoteLink;
        if (!remoteLink.isDeleted) addedLinks++;
      } else if (remoteLink.updatedAt.isAfter(localLink.updatedAt)) {
        linkMap[remoteLink.id] = remoteLink;
        updatedLinks++;
      }
    }

    final mergedItems = itemMap.values.toList()
      ..sort((a, b) => b.updatedAt.compareTo(a.updatedAt));
    final mergedLinks = linkMap.values.toList()
      ..sort((a, b) => b.updatedAt.compareTo(a.updatedAt));

    final mergedDoc = VaultDocument(
      schemaVersion: max(local.schemaVersion, remote.schemaVersion),
      revision: max(local.revision, remote.revision) + 1,
      deviceId: local.deviceId,
      updatedAt: DateTime.now().toUtc(),
      items: mergedItems,
      links: mergedLinks,
    );

    return VaultMergeResult(
      mergedDocument: mergedDoc,
      addedItems: addedItems,
      updatedItems: updatedItems,
      addedLinks: addedLinks,
      updatedLinks: updatedLinks,
    );
  }
}

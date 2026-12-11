import 'package:flutter_test/flutter_test.dart';
import 'package:prism/core/models/asset_category.dart';
import 'package:prism/core/models/asset_link.dart';
import 'package:prism/core/models/vault_document.dart';
import 'package:prism/core/models/vault_item.dart';
import 'package:prism/core/sync/vault_merger.dart';

void main() {
  group('VaultMerger', () {
    final t1 = DateTime.utc(2026, 12, 1, 10, 0);
    final t2 = DateTime.utc(2026, 12, 2, 10, 0);
    final t3 = DateTime.utc(2026, 12, 3, 10, 0);

    VaultItem makeItem(
      String id,
      String title,
      DateTime updatedAt, {
      DateTime? deletedAt,
    }) {
      return VaultItem(
        id: id,
        category: AssetCategory.account,
        title: title,
        createdAt: t1,
        updatedAt: updatedAt,
        deletedAt: deletedAt,
      );
    }

    test('merges disjoint items and increments revision', () {
      final local = VaultDocument(
        revision: 3,
        deviceId: 'device-a',
        updatedAt: t1,
        items: [makeItem('a', 'Local Only', t1)],
        links: const [],
      );
      final remote = VaultDocument(
        revision: 5,
        deviceId: 'device-b',
        updatedAt: t2,
        items: [makeItem('b', 'Remote Only', t2)],
        links: const [],
      );

      final result = VaultMerger.merge(local, remote);
      expect(result.mergedDocument.revision, 6);
      expect(result.mergedDocument.deviceId, 'device-a');
      expect(result.addedItems, 1);
      expect(result.mergedDocument.activeItems.map((e) => e.id).toSet(),
          {'a', 'b'});
    });

    test('resolves conflicts by LWW updatedAt and propagates tombstones', () {
      final local = VaultDocument(
        revision: 2,
        deviceId: 'device-a',
        updatedAt: t2,
        items: [
          makeItem('shared', 'Old Local Title', t1),
          makeItem('deleted-remotely', 'Still Alive Locally', t1),
          makeItem('alive-locally', 'Newer Local Title', t3),
        ],
        links: [
          AssetLink(
            id: 'l1',
            sourceId: 'shared',
            targetId: 'alive-locally',
            relationType: LinkRelationType.relatedTo,
            createdAt: t1,
            updatedAt: t1,
          ),
        ],
      );

      final remote = VaultDocument(
        revision: 4,
        deviceId: 'device-b',
        updatedAt: t3,
        items: [
          makeItem('shared', 'Newer Remote Title', t2),
          makeItem('deleted-remotely', 'Deleted', t3, deletedAt: t3),
          makeItem('alive-locally', 'Older Remote Title', t2),
        ],
        links: [
          AssetLink(
            id: 'l1',
            sourceId: 'shared',
            targetId: 'alive-locally',
            relationType: LinkRelationType.boundEmail,
            createdAt: t1,
            updatedAt: t2,
          ),
          AssetLink(
            id: 'l2',
            sourceId: 'alive-locally',
            targetId: 'shared',
            relationType: LinkRelationType.recoveryOf,
            createdAt: t2,
            updatedAt: t2,
          ),
        ],
      );

      final result = VaultMerger.merge(local, remote);
      final items = {
        for (final i in result.mergedDocument.items) i.id: i,
      };

      expect(items['shared']!.title, 'Newer Remote Title');
      expect(items['deleted-remotely']!.isDeleted, isTrue);
      expect(items['alive-locally']!.title, 'Newer Local Title');
      expect(result.addedLinks, 1);
      expect(result.updatedLinks, 1);
      expect(
        result.mergedDocument.activeLinks
            .firstWhere((l) => l.id == 'l1')
            .relationType,
        LinkRelationType.boundEmail,
      );
    });
  });
}

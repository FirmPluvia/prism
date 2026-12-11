import 'dart:convert';

import 'asset_link.dart';
import 'vault_item.dart';

class VaultDocument {
  static const int currentSchemaVersion = 1;

  final int schemaVersion;
  final int revision;
  final String deviceId;
  final DateTime updatedAt;
  final List<VaultItem> items;
  final List<AssetLink> links;

  const VaultDocument({
    this.schemaVersion = currentSchemaVersion,
    required this.revision,
    required this.deviceId,
    required this.updatedAt,
    required this.items,
    required this.links,
  });

  factory VaultDocument.empty({required String deviceId}) {
    return VaultDocument(
      schemaVersion: currentSchemaVersion,
      revision: 1,
      deviceId: deviceId,
      updatedAt: DateTime.now().toUtc(),
      items: const [],
      links: const [],
    );
  }

  List<VaultItem> get activeItems =>
      items.where((item) => !item.isDeleted).toList();

  List<AssetLink> get activeLinks {
    final activeIds = activeItems.map((e) => e.id).toSet();
    return links
        .where((link) =>
            !link.isDeleted &&
            activeIds.contains(link.sourceId) &&
            activeIds.contains(link.targetId))
        .toList();
  }

  VaultDocument copyWith({
    int? schemaVersion,
    int? revision,
    String? deviceId,
    DateTime? updatedAt,
    List<VaultItem>? items,
    List<AssetLink>? links,
  }) {
    return VaultDocument(
      schemaVersion: schemaVersion ?? this.schemaVersion,
      revision: revision ?? this.revision,
      deviceId: deviceId ?? this.deviceId,
      updatedAt: updatedAt ?? this.updatedAt,
      items: items ?? this.items,
      links: links ?? this.links,
    );
  }

  Map<String, dynamic> toJson() => <String, dynamic>{
        'schemaVersion': schemaVersion,
        'revision': revision,
        'deviceId': deviceId,
        'updatedAt': updatedAt.toUtc().toIso8601String(),
        'items': items.map((e) => e.toJson()).toList(),
        'links': links.map((e) => e.toJson()).toList(),
      };

  String toJsonString() => jsonEncode(toJson());

  factory VaultDocument.fromJson(Map<String, dynamic> json) {
    final now = DateTime.now().toUtc();
    return VaultDocument(
      schemaVersion: (json['schemaVersion'] as num?)?.toInt() ?? 1,
      revision: (json['revision'] as num?)?.toInt() ?? 1,
      deviceId: json['deviceId'] as String? ?? '',
      updatedAt: DateTime.tryParse(json['updatedAt'] as String? ?? '')?.toUtc() ??
          now,
      items: (json['items'] as List<dynamic>? ?? const [])
          .whereType<Map<String, dynamic>>()
          .map(VaultItem.fromJson)
          .toList(),
      links: (json['links'] as List<dynamic>? ?? const [])
          .whereType<Map<String, dynamic>>()
          .map(AssetLink.fromJson)
          .toList(),
    );
  }

  factory VaultDocument.fromJsonString(String raw) {
    return VaultDocument.fromJson(jsonDecode(raw) as Map<String, dynamic>);
  }
}

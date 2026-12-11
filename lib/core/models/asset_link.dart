import 'vault_item.dart';

enum LinkRelationType {
  boundEsim(
    id: 'boundEsim',
    forwardLabel: '绑定手机 / eSIM',
    reverseLabel: '用于注册 / 验证',
  ),
  boundBankCard(
    id: 'boundBankCard',
    forwardLabel: '绑定银行卡',
    reverseLabel: '关联消费 / 账号',
  ),
  boundEmail(
    id: 'boundEmail',
    forwardLabel: '绑定邮箱',
    reverseLabel: '作为注册邮箱',
  ),
  oauthLogin(
    id: 'oauthLogin',
    forwardLabel: '授权登录方式',
    reverseLabel: '授权登录到',
  ),
  billingSource(
    id: 'billingSource',
    forwardLabel: '扣费 / 续费来源',
    reverseLabel: '自动扣费用于',
  ),
  recoveryOf(
    id: 'recoveryOf',
    forwardLabel: '安全恢复方式',
    reverseLabel: '可恢复账号',
  ),
  secretOf(
    id: 'secretOf',
    forwardLabel: '密钥归属 / 用于',
    reverseLabel: '关联开发密钥',
  ),
  relatedTo(
    id: 'relatedTo',
    forwardLabel: '关联资产',
    reverseLabel: '关联资产',
  ),
  custom(
    id: 'custom',
    forwardLabel: '自定义关系',
    reverseLabel: '自定义关系',
  );

  final String id;
  final String forwardLabel;
  final String reverseLabel;

  const LinkRelationType({
    required this.id,
    required this.forwardLabel,
    required this.reverseLabel,
  });

  static LinkRelationType fromId(String? id) {
    for (final v in values) {
      if (v.id == id) return v;
    }
    return LinkRelationType.relatedTo;
  }
}

class AssetLink {
  final String id;
  final String sourceId;
  final String targetId;
  final LinkRelationType relationType;
  final String customLabel;
  final String note;
  final DateTime createdAt;
  final DateTime updatedAt;
  final DateTime? deletedAt;

  const AssetLink({
    required this.id,
    required this.sourceId,
    required this.targetId,
    required this.relationType,
    this.customLabel = '',
    this.note = '',
    required this.createdAt,
    required this.updatedAt,
    this.deletedAt,
  });

  bool get isDeleted => deletedAt != null;

  String labelFor(String perspectiveItemId) {
    if (relationType == LinkRelationType.custom && customLabel.trim().isNotEmpty) {
      return customLabel.trim();
    }
    return perspectiveItemId == sourceId
        ? relationType.forwardLabel
        : relationType.reverseLabel;
  }

  AssetLink copyWith({
    String? id,
    String? sourceId,
    String? targetId,
    LinkRelationType? relationType,
    String? customLabel,
    String? note,
    DateTime? createdAt,
    DateTime? updatedAt,
    DateTime? deletedAt,
    bool clearDeletedAt = false,
  }) {
    return AssetLink(
      id: id ?? this.id,
      sourceId: sourceId ?? this.sourceId,
      targetId: targetId ?? this.targetId,
      relationType: relationType ?? this.relationType,
      customLabel: customLabel ?? this.customLabel,
      note: note ?? this.note,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
      deletedAt: clearDeletedAt ? null : (deletedAt ?? this.deletedAt),
    );
  }

  Map<String, dynamic> toJson() => <String, dynamic>{
        'id': id,
        'sourceId': sourceId,
        'targetId': targetId,
        'relationType': relationType.id,
        'customLabel': customLabel,
        'note': note,
        'createdAt': createdAt.toUtc().toIso8601String(),
        'updatedAt': updatedAt.toUtc().toIso8601String(),
        'deletedAt': deletedAt?.toUtc().toIso8601String(),
      };

  factory AssetLink.fromJson(Map<String, dynamic> json) {
    final now = DateTime.now().toUtc();
    return AssetLink(
      id: json['id'] as String? ?? '',
      sourceId: json['sourceId'] as String? ?? '',
      targetId: json['targetId'] as String? ?? '',
      relationType: LinkRelationType.fromId(json['relationType'] as String?),
      customLabel: json['customLabel'] as String? ?? '',
      note: json['note'] as String? ?? '',
      createdAt: DateTime.tryParse(json['createdAt'] as String? ?? '')?.toUtc() ??
          now,
      updatedAt: DateTime.tryParse(json['updatedAt'] as String? ?? '')?.toUtc() ??
          now,
      deletedAt: json['deletedAt'] != null
          ? DateTime.tryParse(json['deletedAt'] as String)?.toUtc()
          : null,
    );
  }
}

class ResolvedAssetLink {
  final AssetLink link;
  final VaultItem otherItem;
  final bool isOutgoing;

  const ResolvedAssetLink({
    required this.link,
    required this.otherItem,
    required this.isOutgoing,
  });

  String get relationLabel =>
      link.labelFor(isOutgoing ? link.sourceId : link.targetId);
}

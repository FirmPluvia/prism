import '../models/asset_category.dart';
import '../models/vault_item.dart';

class AssetTemplate {
  final String id;
  final String name;
  final AssetCategory category;
  final String defaultTitle;
  final String defaultSubtitle;
  final List<String> tags;
  final String notes;
  final Map<String, dynamic> details;

  const AssetTemplate({
    required this.id,
    required this.name,
    required this.category,
    required this.defaultTitle,
    this.defaultSubtitle = '',
    this.tags = const [],
    this.notes = '',
    this.details = const {},
  });

  static final List<AssetTemplate> all = [
    AssetTemplate(
      id: 'tpl-apple-us',
      name: '美区 Apple ID',
      category: AssetCategory.account,
      defaultTitle: 'Apple ID（美区）',
      tags: const ['美区', '应用商店'],
      notes: '仅在 App Store 媒体与购买项目登录。',
      details: const AccountDetails(
        appName: 'Apple ID',
        region: '美国 (US)',
        loginMethod: '账号密码 + 2FA',
        website: 'https://appleid.apple.com',
      ).toMap(),
    ),
    AssetTemplate(
      id: 'tpl-overseas-sim',
      name: '境外保号 eSIM',
      category: AssetCategory.esim,
      defaultTitle: '境外保号 eSIM',
      tags: const ['保号', '接码'],
      notes: '注意关闭漫游流量，按周期发短信或充值保号。',
      details: const EsimDetails(
        simType: 'eSIM',
        keepAliveRule: '每 180 天发一条短信或余额变动一次',
        keepAliveCycleDays: 180,
        status: '使用中',
      ).toMap(),
    ),
    AssetTemplate(
      id: 'tpl-physical-sim',
      name: '实体副卡 SIM',
      category: AssetCategory.esim,
      defaultTitle: '实体副卡',
      tags: const ['副卡', '接码'],
      details: const EsimDetails(
        simType: '普通 SIM',
        keepAliveCycleDays: 90,
        status: '使用中',
      ).toMap(),
    ),
    AssetTemplate(
      id: 'tpl-virtual-card',
      name: '虚拟 Visa 卡',
      category: AssetCategory.bankCard,
      defaultTitle: '虚拟 Visa 卡',
      tags: const ['订阅扣费', '虚拟卡'],
      details: const BankCardDetails(
        cardType: '虚拟卡',
        network: 'Visa',
        currency: 'USD',
      ).toMap(),
    ),
    AssetTemplate(
      id: 'tpl-cloud-aksk',
      name: '云服务 AK/SK',
      category: AssetCategory.developerKey,
      defaultTitle: '云服务访问密钥',
      tags: const ['云服务', 'API'],
      details: const DeveloperKeyDetails(
        keyType: '云服务 AK/SK',
        environment: 'Production',
      ).toMap(),
    ),
    AssetTemplate(
      id: 'tpl-passport',
      name: '护照证件',
      category: AssetCategory.identityDoc,
      defaultTitle: '个人护照',
      tags: const ['证件', '出入境'],
      details: const IdentityDocDetails(
        docType: '护照',
      ).toMap(),
    ),
    AssetTemplate(
      id: 'tpl-ssl-cert',
      name: '域名 SSL 证书',
      category: AssetCategory.certificate,
      defaultTitle: '域名 TLS/SSL 证书',
      tags: const ['域名', '证书'],
      details: const CertificateDetails(
        certType: '域名 / SSL 证书',
      ).toMap(),
    ),
  ];
}

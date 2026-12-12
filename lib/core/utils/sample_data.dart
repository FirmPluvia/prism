import '../models/asset_category.dart';
import '../models/asset_link.dart';
import '../models/custom_field.dart';
import '../models/vault_document.dart';
import '../models/vault_item.dart';
import 'esim_utils.dart';

class SampleVaultData {
  static const String idEmailMain = 'sample-email-main';
  static const String idGithub = 'sample-github';
  static const String idCardVisa = 'sample-card-visa';
  static const String idCardCmb = 'sample-card-cmb';
  static const String idEsimUk = 'sample-esim-giffgaff';
  static const String idEsimHk = 'sample-esim-clubsim';
  static const String idAppAppleUs = 'sample-app-apple-us';
  static const String idAppChatGpt = 'sample-app-chatgpt';
  static const String idDevGithubSsh = 'sample-dev-github-ssh';

  static const Set<String> sampleItemIds = <String>{
    idEmailMain,
    idGithub,
    idCardVisa,
    idCardCmb,
    idEsimUk,
    idEsimHk,
    idAppAppleUs,
    idAppChatGpt,
    idDevGithubSsh,
  };

  static const Set<String> sampleLinkIds = <String>{
    'sample-link-1',
    'sample-link-2',
    'sample-link-3',
    'sample-link-4',
    'sample-link-5',
    'sample-link-6',
    'sample-link-7',
    'sample-link-8',
  };

  static VaultDocument build({required String deviceId}) {
    final now = DateTime.now().toUtc();
    final esimUrgentDate = EsimUtils.formatDate(
      DateTime.now().add(const Duration(days: 11)),
    );
    final esimHealthyDate = EsimUtils.formatDate(
      DateTime.now().add(const Duration(days: 142)),
    );
    final lastCheckIn = EsimUtils.formatDate(
      DateTime.now().subtract(const Duration(days: 38)),
    );

    final items = <VaultItem>[
      VaultItem(
        id: idEmailMain,
        category: AssetCategory.account,
        title: 'Google 主力邮箱',
        subtitle: 'alex.prism.demo@gmail.com',
        tags: const ['核心邮箱', '海外服务'],
        isFavorite: true,
        notes: '大部分海外账号与 2FA 恢复通知邮箱。',
        details: const AccountDetails(
          username: 'alex.prism.demo',
          email: 'alex.prism.demo@gmail.com',
          phone: '+44 7700 900123',
          password: 'Pr1sm!Demo#G00gle92',
          website: 'https://accounts.google.com',
          totpSecret: 'JBSWY3DPEHPK3PXP',
          recoveryCodes: '4910-8821\n7734-1209',
          loginMethod: '密码 + TOTP 2FA',
        ).toMap(),
        createdAt: now,
        updatedAt: now,
      ),
      VaultItem(
        id: idGithub,
        category: AssetCategory.account,
        title: 'GitHub 开发者账号',
        subtitle: 'alex-dev-prism',
        tags: const ['开发', '代码托管'],
        isFavorite: false,
        notes: '已开启 TOTP 二步验证，SSH 密钥保存在主力工作站。',
        details: const AccountDetails(
          username: 'alex-dev-prism',
          email: 'alex.prism.demo@gmail.com',
          password: 'Gh!94Vault#Prism2026',
          website: 'https://github.com',
          totpSecret: 'GEZDGNBVGY3TQOJQ',
          loginMethod: '邮箱 + TOTP',
        ).toMap(),
        createdAt: now,
        updatedAt: now,
      ),
      VaultItem(
        id: idCardVisa,
        category: AssetCategory.bankCard,
        title: 'Wise 跨境虚拟 Visa',
        subtitle: '海外订阅专用卡',
        tags: const ['虚拟卡', 'USD'],
        isFavorite: true,
        notes: '仅开启线上交易权限，限额 \$200/月。',
        details: const BankCardDetails(
          bankName: 'Wise',
          cardholderName: 'ALEX CHEN',
          cardNumber: '4532015112834242',
          expiryDate: '09/28',
          cvv: '842',
          pin: '2580',
          cardType: '虚拟卡',
          network: 'Visa',
          currency: 'USD / GBP',
          billingAddress: '30 W 26th St, New York, NY 10010',
          boundPhone: '+44 7700 900123',
        ).toMap(),
        createdAt: now,
        updatedAt: now,
      ),
      VaultItem(
        id: idCardCmb,
        category: AssetCategory.bankCard,
        title: '招商银行全币种信用卡',
        subtitle: '日常与海淘备用',
        tags: const ['信用卡', 'CNY'],
        isFavorite: false,
        notes: '绑定国内手机短信提醒，账单日每月 5 号。',
        details: const BankCardDetails(
          bankName: '招商银行',
          cardholderName: 'CHEN ALEX',
          cardNumber: '6225880100008819',
          expiryDate: '11/29',
          cvv: '517',
          cardType: '信用卡',
          network: 'UnionPay 银联',
          currency: 'CNY / USD',
          statementDay: '每月 5 日',
          dueDay: '每月 23 日',
          boundPhone: '+86 138 0013 8000',
        ).toMap(),
        createdAt: now,
        updatedAt: now,
      ),
      VaultItem(
        id: idEsimUk,
        category: AssetCategory.esim,
        title: 'Giffgaff 英国保号卡',
        subtitle: '+44 7700 900123',
        tags: const ['英国', '主力接码'],
        isFavorite: true,
        notes: '切记不要开漫游流量！发送一条国际短信或充值即可延期 180 天。',
        details: EsimDetails(
          simType: 'eSIM',
          provider: 'Giffgaff',
          phoneNumber: '+44 7700 900123',
          region: '英国 (+44)',
          iccid: '8944110000123456789',
          eid: '89049032005008882600000000001234',
          smdpAddress: 'rsp.giffgaff.com',
          activationCode: 'GG-DEMO-9482-PRISM',
          lpaString: 'LPA:1\$rsp.giffgaff.com\$GG-DEMO-9482-PRISM',
          pin: '5555',
          puk: '88192044',
          planInfo: 'Pay As You Go（余额 £10.00）',
          expiryDate: esimUrgentDate,
          keepAliveRule: '每 180 天发一条短信或余额变动一次',
          lastKeepAliveDate: lastCheckIn,
          keepAliveCycleDays: 180,
          status: '使用中',
        ).toMap(),
        customFields: const [
          CustomField(
            id: 'cf-1',
            label: 'WiFi Calling 状态',
            value: '已开启',
          ),
        ],
        createdAt: now,
        updatedAt: now,
      ),
      VaultItem(
        id: idEsimHk,
        category: AssetCategory.esim,
        title: 'ClubSim 香港实体卡',
        subtitle: '+852 6123 9988',
        tags: const ['香港', '接码备用'],
        isFavorite: false,
        notes: '已通过护照实名认证，每年购买 HK\$6 短信包即可保号。',
        details: EsimDetails(
          simType: '普通 SIM',
          provider: 'CSL ClubSim',
          phoneNumber: '+852 6123 9988',
          region: '中国香港 (+852)',
          iccid: '8985200000889911223',
          planInfo: '6 HKD 短讯组合',
          expiryDate: esimHealthyDate,
          keepAliveRule: '每年购买任一最低价组合（约 HK\$6）',
          lastKeepAliveDate: lastCheckIn,
          keepAliveCycleDays: 365,
          status: '使用中',
        ).toMap(),
        createdAt: now,
        updatedAt: now,
      ),
      VaultItem(
        id: idAppAppleUs,
        category: AssetCategory.account,
        title: 'Apple ID（美区）',
        subtitle: 'alex.us.store@gmail.com',
        tags: const ['美区', '应用商店'],
        isFavorite: true,
        notes: '仅在 App Store 媒体与购买项目登录，不登录 iCloud。',
        details: const AccountDetails(
          appName: 'Apple ID',
          username: 'alex.us.store@gmail.com',
          region: '美国 (US)',
          email: 'alex.prism.demo@gmail.com',
          phone: '+44 7700 900123',
          password: 'App1e!US#Store2026',
          loginMethod: '账号密码',
          subscriptionInfo: '礼品卡余额 \$18.50',
          deviceNote: 'iPhone 16 Pro (仅商店)',
        ).toMap(),
        createdAt: now,
        updatedAt: now,
      ),
      VaultItem(
        id: idAppChatGpt,
        category: AssetCategory.account,
        title: 'ChatGPT Plus',
        subtitle: 'Google 授权登录',
        tags: const ['AI', '自动续费'],
        isFavorite: true,
        notes: '每月通过 Wise 虚拟 Visa 自动扣费 \$20。',
        details: const AccountDetails(
          appName: 'ChatGPT / OpenAI',
          username: 'alex.prism.demo@gmail.com',
          region: '美国 (US)',
          email: 'alex.prism.demo@gmail.com',
          phone: '+44 7700 900123',
          loginMethod: '第三方授权',
          oauthProvider: 'Google 主力邮箱',
          subscriptionInfo: 'Plus 订阅（\$20 / 月）',
          renewalDate: '每月 18 日',
        ).toMap(),
        createdAt: now,
        updatedAt: now,
      ),
      VaultItem(
        id: idDevGithubSsh,
        category: AssetCategory.developerKey,
        title: 'GitHub 部署 SSH 密钥',
        subtitle: 'Ed25519 · 生产部署专用',
        tags: const ['SSH', 'GitHub', '生产环境'],
        notes: '用于 CI/CD 与服务器只读拉取代码，绑定于 GitHub 主账号。',
        presetIconKey: 'terminal',
        details: DeveloperKeyDetails(
          keyType: 'SSH 私钥',
          provider: 'GitHub',
          environment: 'Production',
          endpoint: 'git@github.com:prism-demo/deploy.git',
          accessKeyId: 'SHA256:9xKmP4vQ2rT8wL5nJ1cB6zF3hD0yG7aS4eU',
          secretKey:
              '-----BEGIN OPENSSH PRIVATE KEY-----\nb3BlbnNzaC1rZXktdjEAAAAABG5vbmUAAAAEbm9uZQAAAAAAAAABAAAAMwAAAAtzc2gtZW\nQyNTUxOQAAACBQcmlzbURlbW9EZXBsb3lLZXkyMDI2AAAA\n-----END OPENSSH PRIVATE KEY-----',
          publicKey:
              'ssh-ed25519 AAAAC3NzaC1lZDI1NTE5AAAAIPrismDemoDeployKey2026 prism-deploy@github',
          scopes: 'repo:read, workflow',
          expiresAt: esimHealthyDate,
        ).toMap(),
        createdAt: now,
        updatedAt: now,
      ),
    ];

    final links = <AssetLink>[
      AssetLink(
        id: 'sample-link-1',
        sourceId: idEmailMain,
        targetId: idEsimUk,
        relationType: LinkRelationType.boundEsim,
        note: '用于 Google 二次验证与安全通知短信',
        createdAt: now,
        updatedAt: now,
      ),
      AssetLink(
        id: 'sample-link-2',
        sourceId: idGithub,
        targetId: idEmailMain,
        relationType: LinkRelationType.boundEmail,
        note: 'GitHub 主登录邮箱',
        createdAt: now,
        updatedAt: now,
      ),
      AssetLink(
        id: 'sample-link-3',
        sourceId: idCardVisa,
        targetId: idEsimUk,
        relationType: LinkRelationType.boundEsim,
        note: 'Wise 3DS 验证短信接收号码',
        createdAt: now,
        updatedAt: now,
      ),
      AssetLink(
        id: 'sample-link-4',
        sourceId: idAppAppleUs,
        targetId: idEsimUk,
        relationType: LinkRelationType.boundEsim,
        note: 'Apple ID 双重认证受信任电话',
        createdAt: now,
        updatedAt: now,
      ),
      AssetLink(
        id: 'sample-link-5',
        sourceId: idAppChatGpt,
        targetId: idEmailMain,
        relationType: LinkRelationType.oauthLogin,
        note: '使用 Google 账号一键授权登录',
        createdAt: now,
        updatedAt: now,
      ),
      AssetLink(
        id: 'sample-link-6',
        sourceId: idAppChatGpt,
        targetId: idCardVisa,
        relationType: LinkRelationType.billingSource,
        note: '每月 \$20 Plus 订阅扣款卡',
        createdAt: now,
        updatedAt: now,
      ),
      AssetLink(
        id: 'sample-link-7',
        sourceId: idAppAppleUs,
        targetId: idEmailMain,
        relationType: LinkRelationType.recoveryOf,
        note: '美区账号救援通知邮箱',
        createdAt: now,
        updatedAt: now,
      ),
      AssetLink(
        id: 'sample-link-8',
        sourceId: idDevGithubSsh,
        targetId: idGithub,
        relationType: LinkRelationType.secretOf,
        note: 'GitHub 生产部署密钥归属主账号',
        createdAt: now,
        updatedAt: now,
      ),
    ];

    return VaultDocument(
      schemaVersion: VaultDocument.currentSchemaVersion,
      revision: 1,
      deviceId: deviceId,
      updatedAt: now,
      items: items,
      links: links,
    );
  }
}

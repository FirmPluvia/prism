import 'asset_category.dart';
import 'custom_field.dart';

class AccountDetails {
  final String username;
  final String email;
  final String phone;
  final String password;
  final String website;
  final String totpSecret;
  final String recoveryCodes;
  final String loginMethod;
  final String appName;
  final String region;
  final String oauthProvider;
  final String subscriptionInfo;
  final String renewalDate;
  final String deviceNote;

  const AccountDetails({
    this.username = '',
    this.email = '',
    this.phone = '',
    this.password = '',
    this.website = '',
    this.totpSecret = '',
    this.recoveryCodes = '',
    this.loginMethod = '',
    this.appName = '',
    this.region = '',
    this.oauthProvider = '',
    this.subscriptionInfo = '',
    this.renewalDate = '',
    this.deviceNote = '',
  });

  factory AccountDetails.fromMap(Map<String, dynamic> map) {
    return AccountDetails(
      username: map['username'] as String? ?? '',
      email: map['email'] as String? ?? '',
      phone: map['phone'] as String? ?? '',
      password: map['password'] as String? ?? '',
      website: map['website'] as String? ?? '',
      totpSecret: map['totpSecret'] as String? ?? '',
      recoveryCodes: map['recoveryCodes'] as String? ?? '',
      loginMethod: map['loginMethod'] as String? ?? '',
      appName: map['appName'] as String? ?? '',
      region: map['region'] as String? ?? '',
      oauthProvider: map['oauthProvider'] as String? ?? '',
      subscriptionInfo: map['subscriptionInfo'] as String? ?? '',
      renewalDate: map['renewalDate'] as String? ?? '',
      deviceNote: map['deviceNote'] as String? ?? '',
    );
  }

  Map<String, dynamic> toMap() => <String, dynamic>{
        'username': username,
        'email': email,
        'phone': phone,
        'password': password,
        'website': website,
        'totpSecret': totpSecret,
        'recoveryCodes': recoveryCodes,
        'loginMethod': loginMethod,
        if (appName.isNotEmpty) 'appName': appName,
        if (region.isNotEmpty) 'region': region,
        if (oauthProvider.isNotEmpty) 'oauthProvider': oauthProvider,
        if (subscriptionInfo.isNotEmpty) 'subscriptionInfo': subscriptionInfo,
        if (renewalDate.isNotEmpty) 'renewalDate': renewalDate,
        if (deviceNote.isNotEmpty) 'deviceNote': deviceNote,
      };
}

class BankCardDetails {
  final String bankName;
  final String cardholderName;
  final String cardNumber;
  final String expiryDate;
  final String cvv;
  final String pin;
  final String cardType;
  final String network;
  final String currency;
  final String billingAddress;
  final String statementDay;
  final String dueDay;
  final String boundPhone;
  final String cardStyleKey;
  final int? customCardColorValue;
  final int? customCardSecondaryColorValue;
  final String? customCardImageBase64;

  const BankCardDetails({
    this.bankName = '',
    this.cardholderName = '',
    this.cardNumber = '',
    this.expiryDate = '',
    this.cvv = '',
    this.pin = '',
    this.cardType = '借记卡',
    this.network = 'Visa',
    this.currency = 'USD',
    this.billingAddress = '',
    this.statementDay = '',
    this.dueDay = '',
    this.boundPhone = '',
    this.cardStyleKey = '',
    this.customCardColorValue,
    this.customCardSecondaryColorValue,
    this.customCardImageBase64,
  });

  String get last4 {
    final digits = cardNumber.replaceAll(RegExp(r'\D'), '');
    if (digits.length < 4) return digits;
    return digits.substring(digits.length - 4);
  }

  factory BankCardDetails.fromMap(Map<String, dynamic> map) {
    return BankCardDetails(
      bankName: map['bankName'] as String? ?? '',
      cardholderName: map['cardholderName'] as String? ?? '',
      cardNumber: map['cardNumber'] as String? ?? '',
      expiryDate: map['expiryDate'] as String? ?? '',
      cvv: map['cvv'] as String? ?? '',
      pin: map['pin'] as String? ?? '',
      cardType: map['cardType'] as String? ?? '借记卡',
      network: map['network'] as String? ?? 'Visa',
      currency: map['currency'] as String? ?? 'USD',
      billingAddress: map['billingAddress'] as String? ?? '',
      statementDay: map['statementDay'] as String? ?? '',
      dueDay: map['dueDay'] as String? ?? '',
      boundPhone: map['boundPhone'] as String? ?? '',
      cardStyleKey: map['cardStyleKey'] as String? ?? '',
      customCardColorValue: (map['customCardColorValue'] as num?)?.toInt(),
      customCardSecondaryColorValue:
          (map['customCardSecondaryColorValue'] as num?)?.toInt(),
      customCardImageBase64: map['customCardImageBase64'] as String?,
    );
  }

  Map<String, dynamic> toMap() => <String, dynamic>{
        'bankName': bankName,
        'cardholderName': cardholderName,
        'cardNumber': cardNumber,
        'expiryDate': expiryDate,
        'cvv': cvv,
        'pin': pin,
        'cardType': cardType,
        'network': network,
        'currency': currency,
        'billingAddress': billingAddress,
        'statementDay': statementDay,
        'dueDay': dueDay,
        'boundPhone': boundPhone,
        if (cardStyleKey.isNotEmpty) 'cardStyleKey': cardStyleKey,
        if (customCardColorValue != null)
          'customCardColorValue': customCardColorValue,
        if (customCardSecondaryColorValue != null)
          'customCardSecondaryColorValue': customCardSecondaryColorValue,
        if (customCardImageBase64 != null && customCardImageBase64!.isNotEmpty)
          'customCardImageBase64': customCardImageBase64,
      };
}

class EsimDetails {
  final String simType;
  final String provider;
  final String phoneNumber;
  final String region;
  final String iccid;
  final String eid;
  final String smdpAddress;
  final String activationCode;
  final String confirmationCode;
  final String lpaString;
  final String pin;
  final String puk;
  final String planInfo;
  final String expiryDate;
  final String keepAliveRule;
  final String lastKeepAliveDate;
  final int keepAliveCycleDays;
  final String status;

  const EsimDetails({
    this.simType = 'eSIM',
    this.provider = '',
    this.phoneNumber = '',
    this.region = '',
    this.iccid = '',
    this.eid = '',
    this.smdpAddress = '',
    this.activationCode = '',
    this.confirmationCode = '',
    this.lpaString = '',
    this.pin = '',
    this.puk = '',
    this.planInfo = '',
    this.expiryDate = '',
    this.keepAliveRule = '',
    this.lastKeepAliveDate = '',
    this.keepAliveCycleDays = 180,
    this.status = '使用中',
  });

  bool get isPhysicalSim => simType == '普通 SIM';

  factory EsimDetails.fromMap(Map<String, dynamic> map) {
    return EsimDetails(
      simType: map['simType'] as String? ?? 'eSIM',
      provider: map['provider'] as String? ?? '',
      phoneNumber: map['phoneNumber'] as String? ?? '',
      region: map['region'] as String? ?? '',
      iccid: map['iccid'] as String? ?? '',
      eid: map['eid'] as String? ?? '',
      smdpAddress: map['smdpAddress'] as String? ?? '',
      activationCode: map['activationCode'] as String? ?? '',
      confirmationCode: map['confirmationCode'] as String? ?? '',
      lpaString: map['lpaString'] as String? ?? '',
      pin: map['pin'] as String? ?? '',
      puk: map['puk'] as String? ?? '',
      planInfo: map['planInfo'] as String? ?? '',
      expiryDate: map['expiryDate'] as String? ?? '',
      keepAliveRule: map['keepAliveRule'] as String? ?? '',
      lastKeepAliveDate: map['lastKeepAliveDate'] as String? ?? '',
      keepAliveCycleDays: (map['keepAliveCycleDays'] as num?)?.toInt() ?? 180,
      status: map['status'] as String? ?? '使用中',
    );
  }

  Map<String, dynamic> toMap() => <String, dynamic>{
        'simType': simType,
        'provider': provider,
        'phoneNumber': phoneNumber,
        'region': region,
        'iccid': iccid,
        'eid': eid,
        'smdpAddress': smdpAddress,
        'activationCode': activationCode,
        'confirmationCode': confirmationCode,
        'lpaString': lpaString,
        'pin': pin,
        'puk': puk,
        'planInfo': planInfo,
        'expiryDate': expiryDate,
        'keepAliveRule': keepAliveRule,
        'lastKeepAliveDate': lastKeepAliveDate,
        'keepAliveCycleDays': keepAliveCycleDays,
        'status': status,
      };
}

class DeveloperKeyDetails {
  final String keyType;
  final String provider;
  final String environment;
  final String endpoint;
  final String accessKeyId;
  final String secretKey;
  final String publicKey;
  final String passphrase;
  final String scopes;
  final String expiresAt;

  const DeveloperKeyDetails({
    this.keyType = 'API Key / Token',
    this.provider = '',
    this.environment = 'Production',
    this.endpoint = '',
    this.accessKeyId = '',
    this.secretKey = '',
    this.publicKey = '',
    this.passphrase = '',
    this.scopes = '',
    this.expiresAt = '',
  });

  factory DeveloperKeyDetails.fromMap(Map<String, dynamic> map) {
    return DeveloperKeyDetails(
      keyType: map['keyType'] as String? ?? 'API Key / Token',
      provider: map['provider'] as String? ?? '',
      environment: map['environment'] as String? ?? 'Production',
      endpoint: map['endpoint'] as String? ?? '',
      accessKeyId: map['accessKeyId'] as String? ?? '',
      secretKey: map['secretKey'] as String? ?? '',
      publicKey: map['publicKey'] as String? ?? '',
      passphrase: map['passphrase'] as String? ?? '',
      scopes: map['scopes'] as String? ?? '',
      expiresAt: map['expiresAt'] as String? ?? '',
    );
  }

  Map<String, dynamic> toMap() => <String, dynamic>{
        'keyType': keyType,
        'provider': provider,
        'environment': environment,
        'endpoint': endpoint,
        'accessKeyId': accessKeyId,
        'secretKey': secretKey,
        'publicKey': publicKey,
        'passphrase': passphrase,
        'scopes': scopes,
        'expiresAt': expiresAt,
      };
}

class AssetAttachment {
  final String id;
  final String fileName;
  final String mimeType;
  final int sizeBytes;
  final DateTime createdAt;

  const AssetAttachment({
    required this.id,
    required this.fileName,
    this.mimeType = 'image/jpeg',
    this.sizeBytes = 0,
    required this.createdAt,
  });

  Map<String, dynamic> toJson() => <String, dynamic>{
        'id': id,
        'fileName': fileName,
        'mimeType': mimeType,
        'sizeBytes': sizeBytes,
        'createdAt': createdAt.toUtc().toIso8601String(),
      };

  factory AssetAttachment.fromJson(Map<String, dynamic> json) {
    return AssetAttachment(
      id: json['id'] as String? ?? '',
      fileName: json['fileName'] as String? ?? 'image.jpg',
      mimeType: json['mimeType'] as String? ?? 'image/jpeg',
      sizeBytes: (json['sizeBytes'] as num?)?.toInt() ?? 0,
      createdAt:
          DateTime.tryParse(json['createdAt'] as String? ?? '')?.toUtc() ??
              DateTime.now().toUtc(),
    );
  }
}

class IdentityDocDetails {
  final String docType;
  final String docNumber;
  final String holderName;
  final String nationality;
  final String issuingAuthority;
  final String issueDate;
  final String expiryDate;
  final String address;

  const IdentityDocDetails({
    this.docType = '身份证',
    this.docNumber = '',
    this.holderName = '',
    this.nationality = '',
    this.issuingAuthority = '',
    this.issueDate = '',
    this.expiryDate = '',
    this.address = '',
  });

  factory IdentityDocDetails.fromMap(Map<String, dynamic> map) {
    return IdentityDocDetails(
      docType: map['docType'] as String? ?? '身份证',
      docNumber: map['docNumber'] as String? ?? '',
      holderName: map['holderName'] as String? ?? '',
      nationality: map['nationality'] as String? ?? '',
      issuingAuthority: map['issuingAuthority'] as String? ?? '',
      issueDate: map['issueDate'] as String? ?? '',
      expiryDate: map['expiryDate'] as String? ?? '',
      address: map['address'] as String? ?? '',
    );
  }

  Map<String, dynamic> toMap() => <String, dynamic>{
        'docType': docType,
        'docNumber': docNumber,
        'holderName': holderName,
        'nationality': nationality,
        'issuingAuthority': issuingAuthority,
        'issueDate': issueDate,
        'expiryDate': expiryDate,
        'address': address,
      };
}

class CertificateDetails {
  final String certType;
  final String certNumber;
  final String holderName;
  final String issuer;
  final String issueDate;
  final String expiryDate;
  final String verifyUrl;

  const CertificateDetails({
    this.certType = '职业资格证',
    this.certNumber = '',
    this.holderName = '',
    this.issuer = '',
    this.issueDate = '',
    this.expiryDate = '',
    this.verifyUrl = '',
  });

  factory CertificateDetails.fromMap(Map<String, dynamic> map) {
    return CertificateDetails(
      certType: map['certType'] as String? ?? '职业资格证',
      certNumber: map['certNumber'] as String? ?? '',
      holderName: map['holderName'] as String? ?? '',
      issuer: map['issuer'] as String? ?? '',
      issueDate: map['issueDate'] as String? ?? '',
      expiryDate: map['expiryDate'] as String? ?? '',
      verifyUrl: map['verifyUrl'] as String? ?? '',
    );
  }

  Map<String, dynamic> toMap() => <String, dynamic>{
        'certType': certType,
        'certNumber': certNumber,
        'holderName': holderName,
        'issuer': issuer,
        'issueDate': issueDate,
        'expiryDate': expiryDate,
        'verifyUrl': verifyUrl,
      };
}

class CustomAssetDetails {
  final String assetType;
  final String identifier;
  final String secret;
  final String expiryDate;

  const CustomAssetDetails({
    this.assetType = '',
    this.identifier = '',
    this.secret = '',
    this.expiryDate = '',
  });

  factory CustomAssetDetails.fromMap(Map<String, dynamic> map) {
    return CustomAssetDetails(
      assetType: map['assetType'] as String? ?? '',
      identifier: map['identifier'] as String? ?? '',
      secret: map['secret'] as String? ?? '',
      expiryDate: map['expiryDate'] as String? ?? '',
    );
  }

  Map<String, dynamic> toMap() => <String, dynamic>{
        'assetType': assetType,
        'identifier': identifier,
        'secret': secret,
        'expiryDate': expiryDate,
      };
}

class VaultItem {
  final String id;
  final AssetCategory category;
  final String title;
  final String subtitle;
  final List<String> tags;
  final bool isFavorite;
  final String notes;
  final Map<String, dynamic> details;
  final List<CustomField> customFields;
  final List<AssetAttachment> attachments;
  final String? customIconBase64;
  final String? customIconPackage;
  final String? customIconLabel;
  final String? presetIconKey;
  final int? presetIconColorValue;
  final DateTime createdAt;
  final DateTime updatedAt;
  final DateTime? deletedAt;

  const VaultItem({
    required this.id,
    required this.category,
    required this.title,
    this.subtitle = '',
    this.tags = const [],
    this.isFavorite = false,
    this.notes = '',
    this.details = const {},
    this.customFields = const [],
    this.attachments = const [],
    this.customIconBase64,
    this.customIconPackage,
    this.customIconLabel,
    this.presetIconKey,
    this.presetIconColorValue,
    required this.createdAt,
    required this.updatedAt,
    this.deletedAt,
  });

  bool get isDeleted => deletedAt != null;

  AccountDetails get accountDetails => AccountDetails.fromMap(details);
  BankCardDetails get bankCardDetails => BankCardDetails.fromMap(details);
  EsimDetails get esimDetails => EsimDetails.fromMap(details);
  DeveloperKeyDetails get developerKeyDetails =>
      DeveloperKeyDetails.fromMap(details);
  IdentityDocDetails get identityDocDetails =>
      IdentityDocDetails.fromMap(details);
  CertificateDetails get certificateDetails =>
      CertificateDetails.fromMap(details);
  CustomAssetDetails get customDetails => CustomAssetDetails.fromMap(details);

  String? get primaryPassword {
    switch (category) {
      case AssetCategory.account:
        final p = accountDetails.password;
        return p.isEmpty ? null : p;
      case AssetCategory.developerKey:
        final p = developerKeyDetails.passphrase;
        return p.isEmpty ? null : p;
      case AssetCategory.custom:
        final p = customDetails.secret;
        return p.isEmpty ? null : p;
      case AssetCategory.bankCard:
      case AssetCategory.esim:
      case AssetCategory.identityDoc:
      case AssetCategory.certificate:
        return null;
    }
  }

  List<String> get passwordContextTokens {
    final tokens = <String>[title, subtitle];
    switch (category) {
      case AssetCategory.account:
        final d = accountDetails;
        tokens.addAll([
          d.username,
          d.email,
          d.phone,
          d.website,
          d.appName,
        ]);
      case AssetCategory.developerKey:
        final d = developerKeyDetails;
        tokens.addAll([d.provider, d.endpoint, d.accessKeyId, d.keyType]);
      case AssetCategory.identityDoc:
        final d = identityDocDetails;
        tokens.addAll([d.docType, d.docNumber, d.holderName]);
      case AssetCategory.certificate:
        final d = certificateDetails;
        tokens.addAll([d.certType, d.certNumber, d.holderName, d.issuer]);
      case AssetCategory.custom:
        final d = customDetails;
        tokens.addAll([d.assetType, d.identifier]);
      case AssetCategory.bankCard:
        final d = bankCardDetails;
        tokens.addAll([d.bankName, d.cardholderName]);
      case AssetCategory.esim:
        final d = esimDetails;
        tokens.addAll([d.provider, d.phoneNumber]);
    }
    return tokens.where((t) => t.trim().isNotEmpty).toList();
  }

  String? get totpSecret {
    switch (category) {
      case AssetCategory.account:
        final s = accountDetails.totpSecret;
        return s.isEmpty ? null : s;
      default:
        return null;
    }
  }

  String get displaySubtitle {
    if (subtitle.trim().isNotEmpty) return subtitle.trim();
    switch (category) {
      case AssetCategory.account:
        final d = accountDetails;
        if (d.appName.isNotEmpty && d.username.isNotEmpty) {
          return '${d.appName} · ${d.username}';
        }
        if (d.username.isNotEmpty) return d.username;
        if (d.email.isNotEmpty) return d.email;
        if (d.appName.isNotEmpty) return d.appName;
        return d.website;
      case AssetCategory.bankCard:
        final d = bankCardDetails;
        final last4 = d.last4.isNotEmpty ? '尾号 ${d.last4}' : '';
        return [d.bankName, last4].where((e) => e.isNotEmpty).join(' · ');
      case AssetCategory.esim:
        final d = esimDetails;
        return [d.provider, d.phoneNumber].where((e) => e.isNotEmpty).join(' · ');
      case AssetCategory.developerKey:
        final d = developerKeyDetails;
        return [d.provider, d.keyType, d.environment]
            .where((e) => e.isNotEmpty)
            .join(' · ');
      case AssetCategory.identityDoc:
        final d = identityDocDetails;
        return [d.docType, d.holderName].where((e) => e.isNotEmpty).join(' · ');
      case AssetCategory.certificate:
        final d = certificateDetails;
        return [d.certType, d.issuer].where((e) => e.isNotEmpty).join(' · ');
      case AssetCategory.custom:
        final d = customDetails;
        return [d.assetType, d.identifier].where((e) => e.isNotEmpty).join(' · ');
    }
  }

  String get searchCorpus {
    final buffer = <String>[
      title,
      subtitle,
      category.label,
      notes,
      ...tags,
    ];
    switch (category) {
      case AssetCategory.account:
        final d = accountDetails;
        buffer.addAll([
          d.username,
          d.email,
          d.phone,
          d.website,
          d.loginMethod,
          d.appName,
          d.region,
          d.oauthProvider,
          d.subscriptionInfo,
          d.renewalDate,
          d.deviceNote,
        ]);
      case AssetCategory.bankCard:
        final d = bankCardDetails;
        buffer.addAll([
          d.bankName,
          d.cardholderName,
          d.last4,
          d.network,
          d.currency,
          d.cardType,
          d.boundPhone,
        ]);
      case AssetCategory.esim:
        final d = esimDetails;
        buffer.addAll([
          d.simType,
          d.provider,
          d.phoneNumber,
          d.region,
          d.iccid,
          d.planInfo,
          d.keepAliveRule,
          d.status,
        ]);
      case AssetCategory.developerKey:
        final d = developerKeyDetails;
        buffer.addAll([
          d.keyType,
          d.provider,
          d.environment,
          d.endpoint,
          d.accessKeyId,
          d.scopes,
          d.expiresAt,
        ]);
      case AssetCategory.identityDoc:
        final d = identityDocDetails;
        buffer.addAll([
          d.docType,
          d.docNumber,
          d.holderName,
          d.nationality,
          d.issuingAuthority,
          d.expiryDate,
        ]);
      case AssetCategory.certificate:
        final d = certificateDetails;
        buffer.addAll([
          d.certType,
          d.certNumber,
          d.holderName,
          d.issuer,
          d.expiryDate,
        ]);
      case AssetCategory.custom:
        final d = customDetails;
        buffer.addAll([d.assetType, d.identifier]);
    }
    for (final cf in customFields) {
      buffer.add(cf.label);
      if (!cf.isSensitive) buffer.add(cf.value);
    }
    for (final att in attachments) {
      buffer.add(att.fileName);
    }
    return buffer.join(' ').toLowerCase();
  }

  VaultItem copyWith({
    String? id,
    AssetCategory? category,
    String? title,
    String? subtitle,
    List<String>? tags,
    bool? isFavorite,
    String? notes,
    Map<String, dynamic>? details,
    List<CustomField>? customFields,
    List<AssetAttachment>? attachments,
    String? customIconBase64,
    String? customIconPackage,
    String? customIconLabel,
    String? presetIconKey,
    int? presetIconColorValue,
    bool clearCustomIcon = false,
    DateTime? createdAt,
    DateTime? updatedAt,
    DateTime? deletedAt,
    bool clearDeletedAt = false,
  }) {
    return VaultItem(
      id: id ?? this.id,
      category: category ?? this.category,
      title: title ?? this.title,
      subtitle: subtitle ?? this.subtitle,
      tags: tags ?? this.tags,
      isFavorite: isFavorite ?? this.isFavorite,
      notes: notes ?? this.notes,
      details: details ?? this.details,
      customFields: customFields ?? this.customFields,
      attachments: attachments ?? this.attachments,
      customIconBase64: clearCustomIcon
          ? null
          : (customIconBase64 ?? this.customIconBase64),
      customIconPackage: clearCustomIcon
          ? null
          : (customIconPackage ?? this.customIconPackage),
      customIconLabel: clearCustomIcon
          ? null
          : (customIconLabel ?? this.customIconLabel),
      presetIconKey:
          clearCustomIcon ? null : (presetIconKey ?? this.presetIconKey),
      presetIconColorValue: clearCustomIcon
          ? null
          : (presetIconColorValue ?? this.presetIconColorValue),
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
      deletedAt: clearDeletedAt ? null : (deletedAt ?? this.deletedAt),
    );
  }

  Map<String, dynamic> toJson() => <String, dynamic>{
        'id': id,
        'category': category.id,
        'title': title,
        'subtitle': subtitle,
        'tags': tags,
        'isFavorite': isFavorite,
        'notes': notes,
        'details': details,
        'customFields': customFields.map((e) => e.toJson()).toList(),
        if (attachments.isNotEmpty)
          'attachments': attachments.map((e) => e.toJson()).toList(),
        if (customIconBase64 != null) 'customIconBase64': customIconBase64,
        if (customIconPackage != null) 'customIconPackage': customIconPackage,
        if (customIconLabel != null) 'customIconLabel': customIconLabel,
        if (presetIconKey != null) 'presetIconKey': presetIconKey,
        if (presetIconColorValue != null)
          'presetIconColorValue': presetIconColorValue,
        'createdAt': createdAt.toUtc().toIso8601String(),
        'updatedAt': updatedAt.toUtc().toIso8601String(),
        'deletedAt': deletedAt?.toUtc().toIso8601String(),
      };

  factory VaultItem.fromJson(Map<String, dynamic> json) {
    final now = DateTime.now().toUtc();
    return VaultItem(
      id: json['id'] as String? ?? '',
      category: AssetCategory.fromId(json['category'] as String?),
      title: json['title'] as String? ?? '',
      subtitle: json['subtitle'] as String? ?? '',
      tags: (json['tags'] as List<dynamic>? ?? const [])
          .map((e) => e.toString())
          .toList(),
      isFavorite: json['isFavorite'] as bool? ?? false,
      notes: json['notes'] as String? ?? '',
      details: Map<String, dynamic>.from(
        json['details'] as Map<String, dynamic>? ?? const {},
      ),
      customFields: (json['customFields'] as List<dynamic>? ?? const [])
          .whereType<Map<String, dynamic>>()
          .map(CustomField.fromJson)
          .toList(),
      attachments: (json['attachments'] as List<dynamic>? ?? const [])
          .whereType<Map<String, dynamic>>()
          .map(AssetAttachment.fromJson)
          .toList(),
      customIconBase64: json['customIconBase64'] as String?,
      customIconPackage: json['customIconPackage'] as String?,
      customIconLabel: json['customIconLabel'] as String?,
      presetIconKey: json['presetIconKey'] as String?,
      presetIconColorValue: (json['presetIconColorValue'] as num?)?.toInt(),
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

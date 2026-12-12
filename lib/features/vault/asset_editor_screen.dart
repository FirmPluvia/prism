import 'dart:convert';

import 'package:file_picker/file_picker.dart';
import 'package:material_ui/material_ui.dart';
import 'package:uuid/uuid.dart';

import '../../core/constants/app_theme.dart';
import '../../core/constants/bank_card_styles.dart';
import '../../core/crypto/password_generator.dart';
import '../../core/models/asset_category.dart';
import '../../core/models/custom_field.dart';
import '../../core/models/vault_item.dart';
import '../../core/services/qr_decode_service.dart';
import '../../core/state/vault_controller.dart';
import '../../core/utils/card_utils.dart';
import '../../core/utils/esim_utils.dart';
import '../../widgets/app_icon_picker_sheet.dart';
import '../../widgets/asset_avatar.dart';
import '../../widgets/attachment_gallery.dart';
import '../../widgets/cartoon_theme_decor.dart';
import '../../widgets/password_generator_sheet.dart';
import 'link_picker_dialog.dart';

class AssetEditorScreen extends StatefulWidget {
  final VaultController controller;
  final VaultItem? editingItem;
  final VaultItem? cloneFromItem;
  final AssetCategory? initialCategory;

  const AssetEditorScreen({
    super.key,
    required this.controller,
    this.editingItem,
    this.cloneFromItem,
    this.initialCategory,
  });

  @override
  State<AssetEditorScreen> createState() => _AssetEditorScreenState();
}

class _AssetEditorScreenState extends State<AssetEditorScreen> {
  final _formKey = GlobalKey<FormState>();
  final _uuid = const Uuid();

  late AssetCategory _category;
  late bool _isFavorite;
  late List<String> _tags;
  late List<CustomField> _customFields;
  late List<AssetAttachment> _attachments;
  final List<String> _removedAttachmentIds = [];
  final List<LinkPickerResult> _pendingLinks = [];
  String? _customIconBase64;
  String? _customIconPackage;
  String? _customIconLabel;
  String? _presetIconKey;
  int? _presetIconColorValue;

  // Common controllers
  late TextEditingController _titleCtrl;
  late TextEditingController _subtitleCtrl;
  late TextEditingController _notesCtrl;
  final _tagInputCtrl = TextEditingController();

  // Account controllers
  late TextEditingController _accUserCtrl;
  late TextEditingController _accEmailCtrl;
  late TextEditingController _accPhoneCtrl;
  late TextEditingController _accPassCtrl;
  late TextEditingController _accSiteCtrl;
  late TextEditingController _accTotpCtrl;
  late TextEditingController _accRecoveryCtrl;
  late TextEditingController _accLoginMethodCtrl;
  late TextEditingController _accAppNameCtrl;
  late TextEditingController _accRegionCtrl;
  late TextEditingController _accOauthCtrl;
  late TextEditingController _accSubCtrl;
  late TextEditingController _accRenewalCtrl;
  late TextEditingController _accDeviceCtrl;

  // BankCard controllers
  late TextEditingController _cardBankCtrl;
  late TextEditingController _cardHolderCtrl;
  late TextEditingController _cardNumberCtrl;
  late TextEditingController _cardExpiryCtrl;
  late TextEditingController _cardCvvCtrl;
  late TextEditingController _cardPinCtrl;
  late String _cardType;
  late String _cardNetwork;
  late TextEditingController _cardCurrencyCtrl;
  late TextEditingController _cardBillingCtrl;
  late TextEditingController _cardStmtDayCtrl;
  late TextEditingController _cardDueDayCtrl;
  late TextEditingController _cardPhoneCtrl;
  late String _cardStyleKey;
  int? _customCardColorValue;
  int? _customCardSecondaryColorValue;
  String? _customCardImageBase64;

  // SIM / eSIM controllers
  late String _esimSimType;
  late TextEditingController _esimProviderCtrl;
  late TextEditingController _esimPhoneCtrl;
  late TextEditingController _esimRegionCtrl;
  late TextEditingController _esimIccidCtrl;
  late TextEditingController _esimEidCtrl;
  late TextEditingController _esimSmdpCtrl;
  late TextEditingController _esimActCtrl;
  late TextEditingController _esimConfCtrl;
  late TextEditingController _esimLpaCtrl;
  late TextEditingController _esimPinCtrl;
  late TextEditingController _esimPukCtrl;
  late TextEditingController _esimPlanCtrl;
  late TextEditingController _esimExpiryCtrl;
  late TextEditingController _esimRuleCtrl;
  late TextEditingController _esimLastCheckCtrl;
  late TextEditingController _esimCycleDaysCtrl;
  late String _esimStatus;

  // DeveloperKey controllers
  late String _devKeyType;
  late String _devEnv;
  late TextEditingController _devProviderCtrl;
  late TextEditingController _devEndpointCtrl;
  late TextEditingController _devAccessKeyIdCtrl;
  late TextEditingController _devSecretKeyCtrl;
  late TextEditingController _devPublicKeyCtrl;
  late TextEditingController _devPassphraseCtrl;
  late TextEditingController _devScopesCtrl;
  late TextEditingController _devExpiresAtCtrl;

  // IdentityDoc controllers
  late String _docType;
  late TextEditingController _docNumberCtrl;
  late TextEditingController _docHolderCtrl;
  late TextEditingController _docNationalityCtrl;
  late TextEditingController _docAuthorityCtrl;
  late TextEditingController _docIssueDateCtrl;
  late TextEditingController _docExpiryDateCtrl;
  late TextEditingController _docAddressCtrl;

  // Certificate controllers
  late String _certType;
  late TextEditingController _certNumberCtrl;
  late TextEditingController _certHolderCtrl;
  late TextEditingController _certIssuerCtrl;
  late TextEditingController _certIssueDateCtrl;
  late TextEditingController _certExpiryDateCtrl;
  late TextEditingController _certVerifyUrlCtrl;

  // Custom asset controllers
  late TextEditingController _cusTypeCtrl;
  late TextEditingController _cusIdCtrl;
  late TextEditingController _cusSecretCtrl;
  late TextEditingController _cusExpiryCtrl;

  bool _saving = false;

  @override
  void initState() {
    super.initState();
    final item = widget.editingItem ?? widget.cloneFromItem;
    final isClone = widget.editingItem == null && widget.cloneFromItem != null;
    _category =
        item?.category ?? widget.initialCategory ?? AssetCategory.account;
    _isFavorite = isClone ? false : (item?.isFavorite ?? false);
    _tags = List<String>.from(item?.tags ?? const []);
    _customFields = List<CustomField>.from(item?.customFields ?? const []);
    _attachments = isClone
        ? <AssetAttachment>[]
        : List<AssetAttachment>.from(item?.attachments ?? const []);
    _customIconBase64 = item?.customIconBase64;
    _customIconPackage = item?.customIconPackage;
    _customIconLabel = item?.customIconLabel;
    _presetIconKey = item?.presetIconKey;
    _presetIconColorValue = item?.presetIconColorValue;

    final rawTitle = item?.title ?? '';
    _titleCtrl = TextEditingController(
      text: isClone && rawTitle.isNotEmpty ? '$rawTitle（副本）' : rawTitle,
    );
    _subtitleCtrl = TextEditingController(text: item?.subtitle ?? '');
    _notesCtrl = TextEditingController(text: item?.notes ?? '');

    final acc = item?.accountDetails ?? const AccountDetails();
    _accUserCtrl = TextEditingController(text: acc.username);
    _accEmailCtrl = TextEditingController(text: acc.email);
    _accPhoneCtrl = TextEditingController(text: acc.phone);
    _accPassCtrl = TextEditingController(text: acc.password);
    _accSiteCtrl = TextEditingController(text: acc.website);
    _accTotpCtrl = TextEditingController(text: acc.totpSecret);
    _accRecoveryCtrl = TextEditingController(text: acc.recoveryCodes);
    _accLoginMethodCtrl = TextEditingController(text: acc.loginMethod);
    _accAppNameCtrl = TextEditingController(text: acc.appName);
    _accRegionCtrl = TextEditingController(text: acc.region);
    _accOauthCtrl = TextEditingController(text: acc.oauthProvider);
    _accSubCtrl = TextEditingController(text: acc.subscriptionInfo);
    _accRenewalCtrl = TextEditingController(text: acc.renewalDate);
    _accDeviceCtrl = TextEditingController(text: acc.deviceNote);

    final card = item?.bankCardDetails ?? const BankCardDetails();
    _cardBankCtrl = TextEditingController(text: card.bankName);
    _cardHolderCtrl = TextEditingController(text: card.cardholderName);
    _cardNumberCtrl = TextEditingController(text: card.cardNumber);
    _cardExpiryCtrl = TextEditingController(text: card.expiryDate);
    _cardCvvCtrl = TextEditingController(text: card.cvv);
    _cardPinCtrl = TextEditingController(text: card.pin);
    _cardType = card.cardType.isEmpty ? '借记卡' : card.cardType;
    _cardNetwork = card.network.isEmpty ? 'Visa' : card.network;
    _cardCurrencyCtrl = TextEditingController(text: card.currency);
    _cardBillingCtrl = TextEditingController(text: card.billingAddress);
    _cardStmtDayCtrl = TextEditingController(text: card.statementDay);
    _cardDueDayCtrl = TextEditingController(text: card.dueDay);
    _cardPhoneCtrl = TextEditingController(text: card.boundPhone);
    _cardStyleKey = card.cardStyleKey;
    _customCardColorValue = card.customCardColorValue;
    _customCardSecondaryColorValue = card.customCardSecondaryColorValue;
    _customCardImageBase64 = card.customCardImageBase64;

    final esim = item?.esimDetails ?? const EsimDetails();
    _esimSimType = esim.simType == '普通 SIM' ? '普通 SIM' : 'eSIM';
    _esimProviderCtrl = TextEditingController(text: esim.provider);
    _esimPhoneCtrl = TextEditingController(text: esim.phoneNumber);
    _esimRegionCtrl = TextEditingController(text: esim.region);
    _esimIccidCtrl = TextEditingController(text: esim.iccid);
    _esimEidCtrl = TextEditingController(text: esim.eid);
    _esimSmdpCtrl = TextEditingController(text: esim.smdpAddress);
    _esimActCtrl = TextEditingController(text: esim.activationCode);
    _esimConfCtrl = TextEditingController(text: esim.confirmationCode);
    _esimLpaCtrl = TextEditingController(text: esim.lpaString);
    _esimPinCtrl = TextEditingController(text: esim.pin);
    _esimPukCtrl = TextEditingController(text: esim.puk);
    _esimPlanCtrl = TextEditingController(text: esim.planInfo);
    _esimExpiryCtrl = TextEditingController(text: esim.expiryDate);
    _esimRuleCtrl = TextEditingController(text: esim.keepAliveRule);
    _esimLastCheckCtrl = TextEditingController(text: esim.lastKeepAliveDate);
    _esimCycleDaysCtrl = TextEditingController(
      text: esim.keepAliveCycleDays.toString(),
    );
    _esimStatus = esim.status.isEmpty ? '使用中' : esim.status;

    final dev = item?.developerKeyDetails ?? const DeveloperKeyDetails();
    _devKeyType = dev.keyType.isEmpty ? 'API Key / Token' : dev.keyType;
    _devEnv = dev.environment.isEmpty ? 'Production' : dev.environment;
    _devProviderCtrl = TextEditingController(text: dev.provider);
    _devEndpointCtrl = TextEditingController(text: dev.endpoint);
    _devAccessKeyIdCtrl = TextEditingController(text: dev.accessKeyId);
    _devSecretKeyCtrl = TextEditingController(text: dev.secretKey);
    _devPublicKeyCtrl = TextEditingController(text: dev.publicKey);
    _devPassphraseCtrl = TextEditingController(text: dev.passphrase);
    _devScopesCtrl = TextEditingController(text: dev.scopes);
    _devExpiresAtCtrl = TextEditingController(text: dev.expiresAt);

    final doc = item?.identityDocDetails ?? const IdentityDocDetails();
    _docType = doc.docType.isEmpty ? '身份证' : doc.docType;
    _docNumberCtrl = TextEditingController(text: doc.docNumber);
    _docHolderCtrl = TextEditingController(text: doc.holderName);
    _docNationalityCtrl = TextEditingController(text: doc.nationality);
    _docAuthorityCtrl = TextEditingController(text: doc.issuingAuthority);
    _docIssueDateCtrl = TextEditingController(text: doc.issueDate);
    _docExpiryDateCtrl = TextEditingController(text: doc.expiryDate);
    _docAddressCtrl = TextEditingController(text: doc.address);

    final cert = item?.certificateDetails ?? const CertificateDetails();
    _certType = cert.certType.isEmpty ? '职业资格证' : cert.certType;
    _certNumberCtrl = TextEditingController(text: cert.certNumber);
    _certHolderCtrl = TextEditingController(text: cert.holderName);
    _certIssuerCtrl = TextEditingController(text: cert.issuer);
    _certIssueDateCtrl = TextEditingController(text: cert.issueDate);
    _certExpiryDateCtrl = TextEditingController(text: cert.expiryDate);
    _certVerifyUrlCtrl = TextEditingController(text: cert.verifyUrl);

    final cus = item?.customDetails ?? const CustomAssetDetails();
    _cusTypeCtrl = TextEditingController(text: cus.assetType);
    _cusIdCtrl = TextEditingController(text: cus.identifier);
    _cusSecretCtrl = TextEditingController(text: cus.secret);
    _cusExpiryCtrl = TextEditingController(text: cus.expiryDate);
  }

  @override
  void dispose() {
    for (final c in [
      _titleCtrl,
      _subtitleCtrl,
      _notesCtrl,
      _tagInputCtrl,
      _accUserCtrl,
      _accEmailCtrl,
      _accPhoneCtrl,
      _accPassCtrl,
      _accSiteCtrl,
      _accTotpCtrl,
      _accRecoveryCtrl,
      _accLoginMethodCtrl,
      _accAppNameCtrl,
      _accRegionCtrl,
      _accOauthCtrl,
      _accSubCtrl,
      _accRenewalCtrl,
      _accDeviceCtrl,
      _cardBankCtrl,
      _cardHolderCtrl,
      _cardNumberCtrl,
      _cardExpiryCtrl,
      _cardCvvCtrl,
      _cardPinCtrl,
      _cardCurrencyCtrl,
      _cardBillingCtrl,
      _cardStmtDayCtrl,
      _cardDueDayCtrl,
      _cardPhoneCtrl,
      _esimProviderCtrl,
      _esimPhoneCtrl,
      _esimRegionCtrl,
      _esimIccidCtrl,
      _esimEidCtrl,
      _esimSmdpCtrl,
      _esimActCtrl,
      _esimConfCtrl,
      _esimLpaCtrl,
      _esimPinCtrl,
      _esimPukCtrl,
      _esimPlanCtrl,
      _esimExpiryCtrl,
      _esimRuleCtrl,
      _esimLastCheckCtrl,
      _esimCycleDaysCtrl,
      _devProviderCtrl,
      _devEndpointCtrl,
      _devAccessKeyIdCtrl,
      _devSecretKeyCtrl,
      _devPublicKeyCtrl,
      _devPassphraseCtrl,
      _devScopesCtrl,
      _devExpiresAtCtrl,
      _docNumberCtrl,
      _docHolderCtrl,
      _docNationalityCtrl,
      _docAuthorityCtrl,
      _docIssueDateCtrl,
      _docExpiryDateCtrl,
      _docAddressCtrl,
      _certNumberCtrl,
      _certHolderCtrl,
      _certIssuerCtrl,
      _certIssueDateCtrl,
      _certExpiryDateCtrl,
      _certVerifyUrlCtrl,
      _cusTypeCtrl,
      _cusIdCtrl,
      _cusSecretCtrl,
      _cusExpiryCtrl,
    ]) {
      c.dispose();
    }
    super.dispose();
  }

  void _addTag() {
    final raw = _tagInputCtrl.text.trim();
    if (raw.isEmpty) return;
    if (!_tags.contains(raw)) {
      setState(() => _tags.add(raw));
    }
    _tagInputCtrl.clear();
  }

  Future<void> _pickDateInto(TextEditingController target) async {
    final initial = EsimUtils.parseDate(target.text) ?? DateTime.now();
    final picked = await showDatePicker(
      context: context,
      initialDate: initial,
      firstDate: DateTime(2020),
      lastDate: DateTime(2040),
    );
    if (picked != null) {
      setState(() => target.text = EsimUtils.formatDate(picked));
    }
  }

  void _parseLpa() {
    final parsed = EsimUtils.parseLpaString(_esimLpaCtrl.text);
    if (parsed == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text(r'未识别到标准 LPA:1$SM-DP+$激活码 格式')),
      );
      return;
    }
    setState(() {
      _esimSmdpCtrl.text = parsed.smdpAddress;
      _esimActCtrl.text = parsed.activationCode;
      _esimConfCtrl.text = parsed.confirmationCode;
    });
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('已从 LPA 解析 SM-DP+ 与激活码')),
    );
  }

  void _buildLpa() {
    final built = EsimUtils.buildLpaString(
      smdpAddress: _esimSmdpCtrl.text,
      activationCode: _esimActCtrl.text,
      confirmationCode: _esimConfCtrl.text,
    );
    if (built.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('请先填写 SM-DP+ 地址或激活码')),
      );
      return;
    }
    setState(() => _esimLpaCtrl.text = built);
  }

  Future<void> _addCustomFieldDialog({String? initialLabel}) async {
    final labelCtrl = TextEditingController(text: initialLabel ?? '');
    final valCtrl = TextEditingController();
    var isSensitive = false;

    final created = await showDialog<CustomField>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setDialog) => AlertDialog(
          title: const Text('新增自定义字段'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(
                controller: labelCtrl,
                decoration: const InputDecoration(labelText: '字段名称（如：安全提问）'),
              ),
              const SizedBox(height: 10),
              TextField(
                controller: valCtrl,
                decoration: const InputDecoration(labelText: '字段内容'),
              ),
              const SizedBox(height: 8),
              SwitchListTile(
                contentPadding: EdgeInsets.zero,
                title: const Text('标记为敏感内容（默认掩码）'),
                value: isSensitive,
                onChanged: (v) => setDialog(() => isSensitive = v),
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(ctx).pop(),
              child: const Text('取消'),
            ),
            FilledButton(
              onPressed: () {
                if (labelCtrl.text.trim().isEmpty) return;
                Navigator.of(ctx).pop(
                  CustomField(
                    id: _uuid.v4(),
                    label: labelCtrl.text.trim(),
                    value: valCtrl.text,
                    isSensitive: isSensitive,
                  ),
                );
              },
              child: const Text('添加'),
            ),
          ],
        ),
      ),
    );
    labelCtrl.dispose();
    valCtrl.dispose();
    if (created != null) {
      setState(() => _customFields.add(created));
    }
  }

  Map<String, dynamic> _collectDetails() {
    switch (_category) {
      case AssetCategory.account:
        return AccountDetails(
          username: _accUserCtrl.text.trim(),
          email: _accEmailCtrl.text.trim(),
          phone: _accPhoneCtrl.text.trim(),
          password: _accPassCtrl.text,
          website: _accSiteCtrl.text.trim(),
          totpSecret: _accTotpCtrl.text.trim(),
          recoveryCodes: _accRecoveryCtrl.text.trim(),
          loginMethod: _accLoginMethodCtrl.text.trim(),
          appName: _accAppNameCtrl.text.trim(),
          region: _accRegionCtrl.text.trim(),
          oauthProvider: _accOauthCtrl.text.trim(),
          subscriptionInfo: _accSubCtrl.text.trim(),
          renewalDate: _accRenewalCtrl.text.trim(),
          deviceNote: _accDeviceCtrl.text.trim(),
        ).toMap();
      case AssetCategory.bankCard:
        return BankCardDetails(
          bankName: _cardBankCtrl.text.trim(),
          cardholderName: _cardHolderCtrl.text.trim(),
          cardNumber: CardUtils.digitsOnly(_cardNumberCtrl.text),
          expiryDate: _cardExpiryCtrl.text.trim(),
          cvv: _cardCvvCtrl.text.trim(),
          pin: _cardPinCtrl.text.trim(),
          cardType: _cardType,
          network: _cardNetwork,
          currency: _cardCurrencyCtrl.text.trim(),
          billingAddress: _cardBillingCtrl.text.trim(),
          statementDay: _cardStmtDayCtrl.text.trim(),
          dueDay: _cardDueDayCtrl.text.trim(),
          boundPhone: _cardPhoneCtrl.text.trim(),
          cardStyleKey: _cardStyleKey,
          customCardColorValue: _customCardColorValue,
          customCardSecondaryColorValue: _customCardSecondaryColorValue,
          customCardImageBase64: _customCardImageBase64,
        ).toMap();
      case AssetCategory.esim:
        final isPhysical = _esimSimType == '普通 SIM';
        final lpa = isPhysical
            ? ''
            : (_esimLpaCtrl.text.trim().isNotEmpty
                ? _esimLpaCtrl.text.trim()
                : EsimUtils.buildLpaString(
                    smdpAddress: _esimSmdpCtrl.text,
                    activationCode: _esimActCtrl.text,
                    confirmationCode: _esimConfCtrl.text,
                  ));
        return EsimDetails(
          simType: _esimSimType,
          provider: _esimProviderCtrl.text.trim(),
          phoneNumber: _esimPhoneCtrl.text.trim(),
          region: _esimRegionCtrl.text.trim(),
          iccid: _esimIccidCtrl.text.trim(),
          eid: isPhysical ? '' : _esimEidCtrl.text.trim(),
          smdpAddress: isPhysical ? '' : _esimSmdpCtrl.text.trim(),
          activationCode: isPhysical ? '' : _esimActCtrl.text.trim(),
          confirmationCode: isPhysical ? '' : _esimConfCtrl.text.trim(),
          lpaString: lpa,
          pin: _esimPinCtrl.text.trim(),
          puk: _esimPukCtrl.text.trim(),
          planInfo: _esimPlanCtrl.text.trim(),
          expiryDate: _esimExpiryCtrl.text.trim(),
          keepAliveRule: _esimRuleCtrl.text.trim(),
          lastKeepAliveDate: _esimLastCheckCtrl.text.trim(),
          keepAliveCycleDays:
              int.tryParse(_esimCycleDaysCtrl.text.trim()) ?? 180,
          status: _esimStatus,
        ).toMap();
      case AssetCategory.developerKey:
        return DeveloperKeyDetails(
          keyType: _devKeyType,
          provider: _devProviderCtrl.text.trim(),
          environment: _devEnv,
          endpoint: _devEndpointCtrl.text.trim(),
          accessKeyId: _devAccessKeyIdCtrl.text.trim(),
          secretKey: _devSecretKeyCtrl.text,
          publicKey: _devPublicKeyCtrl.text.trim(),
          passphrase: _devPassphraseCtrl.text,
          scopes: _devScopesCtrl.text.trim(),
          expiresAt: _devExpiresAtCtrl.text.trim(),
        ).toMap();
      case AssetCategory.identityDoc:
        return IdentityDocDetails(
          docType: _docType,
          docNumber: _docNumberCtrl.text.trim(),
          holderName: _docHolderCtrl.text.trim(),
          nationality: _docNationalityCtrl.text.trim(),
          issuingAuthority: _docAuthorityCtrl.text.trim(),
          issueDate: _docIssueDateCtrl.text.trim(),
          expiryDate: _docExpiryDateCtrl.text.trim(),
          address: _docAddressCtrl.text.trim(),
        ).toMap();
      case AssetCategory.certificate:
        return CertificateDetails(
          certType: _certType,
          certNumber: _certNumberCtrl.text.trim(),
          holderName: _certHolderCtrl.text.trim(),
          issuer: _certIssuerCtrl.text.trim(),
          issueDate: _certIssueDateCtrl.text.trim(),
          expiryDate: _certExpiryDateCtrl.text.trim(),
          verifyUrl: _certVerifyUrlCtrl.text.trim(),
        ).toMap();
      case AssetCategory.custom:
        return CustomAssetDetails(
          assetType: _cusTypeCtrl.text.trim(),
          identifier: _cusIdCtrl.text.trim(),
          secret: _cusSecretCtrl.text,
          expiryDate: _cusExpiryCtrl.text.trim(),
        ).toMap();
    }
  }

  Future<void> _pickImageAttachment() async {
    final picked = await FilePicker.pickFile(
      dialogTitle: '选择要加密保存的图片（证件/证书/凭据）',
      type: FileType.image,
    );
    if (picked == null || !mounted) return;
    final bytes = await picked.readAsBytes();
    if (bytes.isEmpty || !mounted) return;
    final fileName = picked.name;
    final lower = fileName.toLowerCase();
    final mime = lower.endsWith('.png')
        ? 'image/png'
        : (lower.endsWith('.webp') ? 'image/webp' : 'image/jpeg');
    final saved = await widget.controller.saveAttachment(
      bytes,
      fileName: fileName,
      mimeType: mime,
    );
    if (!mounted) return;
    setState(() => _attachments.add(saved));
  }

  Future<void> _save() async {
    if (!(_formKey.currentState?.validate() ?? false)) return;
    setState(() => _saving = true);
    try {
      final now = DateTime.now().toUtc();
      final itemId = widget.editingItem?.id ?? widget.controller.newId();
      final item = VaultItem(
        id: itemId,
        category: _category,
        title: _titleCtrl.text.trim(),
        subtitle: _subtitleCtrl.text.trim(),
        tags: _tags,
        isFavorite: _isFavorite,
        notes: _notesCtrl.text.trim(),
        details: _collectDetails(),
        customFields: _customFields,
        attachments: _attachments,
        customIconBase64: _customIconBase64,
        customIconPackage: _customIconPackage,
        customIconLabel: _customIconLabel,
        presetIconKey: _presetIconKey,
        presetIconColorValue: _presetIconColorValue,
        createdAt: widget.editingItem?.createdAt ?? now,
        updatedAt: now,
      );

      await widget.controller.upsertItem(item);
      for (final removedId in _removedAttachmentIds) {
        await widget.controller.deleteAttachmentFile(removedId);
      }
      for (final pending in _pendingLinks) {
        await widget.controller.addLink(
          sourceId: itemId,
          targetId: pending.targetItem.id,
          relationType: pending.relationType,
          customLabel: pending.customLabel,
          note: pending.note,
        );
      }

      if (mounted) Navigator.of(context).pop();
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  Future<void> _pickAppIcon() async {
    final result = await showAppIconPickerSheet(
      context,
      hasCustomIcon: _customIconBase64 != null || _presetIconKey != null,
      accentColor: _category.accentColor,
      initialPresetColorValue: _presetIconColorValue,
    );
    if (result == null || !mounted) return;

    setState(() {
      if (result.cleared) {
        _customIconBase64 = null;
        _customIconPackage = null;
        _customIconLabel = null;
        _presetIconKey = null;
        _presetIconColorValue = null;
      } else {
        _customIconBase64 = result.iconBase64;
        _customIconPackage = result.packageName;
        _customIconLabel = result.appName;
        _presetIconKey = result.presetIconKey;
        _presetIconColorValue =
            result.presetIconKey != null ? result.presetColorValue : null;
        final appName = result.appName?.trim() ?? '';
        if (result.iconBase64 != null && appName.isNotEmpty) {
          if (_titleCtrl.text.trim().isEmpty) {
            _titleCtrl.text = appName;
          }
          if (_category == AssetCategory.account &&
              _accAppNameCtrl.text.trim().isEmpty) {
            _accAppNameCtrl.text = appName;
          }
        }
      }
    });
  }

  Future<void> _scanQrInto(
    TextEditingController target, {
    bool parseLpaAfter = false,
  }) async {
    if (!QrDecodeService.instance.isSupported) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('当前平台暂不支持本地二维码识别')),
      );
      return;
    }
    final mode = await showModalBottomSheet<String>(
      context: context,
      showDragHandle: true,
      builder: (ctx) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 4, 16, 20),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const Text(
                '本地离线识别二维码',
                style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700),
              ),
              const SizedBox(height: 8),
              ListTile(
                leading: const Icon(Icons.photo_camera_outlined),
                title: const Text('拍照扫码识别'),
                subtitle: const Text('调用系统相机拍摄二维码并离线解析'),
                onTap: () => Navigator.of(ctx).pop('camera'),
              ),
              ListTile(
                leading: const Icon(Icons.photo_library_outlined),
                title: const Text('从相册 / 截图识别'),
                subtitle: const Text('选择本地二维码图片并离线解析'),
                onTap: () => Navigator.of(ctx).pop('gallery'),
              ),
            ],
          ),
        ),
      ),
    );
    if (mode == null || !mounted) return;
    final decoded = mode == 'camera'
        ? await QrDecodeService.instance.captureAndDecodeQr()
        : await QrDecodeService.instance.pickImageAndDecodeQr();
    if (!mounted) return;
    if (decoded == null || decoded.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('未能识别到有效的二维码内容')),
      );
      return;
    }
    setState(() => target.text = decoded);
    if (parseLpaAfter) {
      _parseLpa();
    } else {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('已识别并填入二维码内容')),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final isEditing = widget.editingItem != null;
    final hasOtherItems = widget.controller.activeItems
        .any((e) => e.id != (widget.editingItem?.id ?? ''));
    final scheme = Theme.of(context).colorScheme;
    final hasAnyCustomIcon =
        _customIconBase64 != null || _presetIconKey != null;
    final themePreset = widget.controller.prefs.themePreset;

    return Scaffold(
      appBar: AppBar(
        title: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (themePreset.isCartoon) ...[
              CartoonMascotBadge(preset: themePreset, size: 28),
              const SizedBox(width: 8),
            ],
            Text(isEditing ? '编辑资产' : '新增资产'),
          ],
        ),
        actions: [
          IconButton(
            tooltip: _isFavorite ? '取消收藏' : '设为收藏',
            onPressed: () => setState(() => _isFavorite = !_isFavorite),
            icon: Icon(
              _isFavorite ? Icons.star_rounded : Icons.star_border_rounded,
            ),
          ),
          Padding(
            padding: const EdgeInsets.only(right: 8),
            child: FilledButton(
              onPressed: _saving ? null : _save,
              child: Text(_saving ? '保存中...' : '保存'),
            ),
          ),
        ],
      ),
      body: Form(
        key: _formKey,
        child: ListView(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 40),
          children: [
            CartoonEditorBanner(
              preset: themePreset,
              isEditing: isEditing,
            ),
            if (!isEditing) ...[
              Row(
                children: [
                  const Text(
                    '资产类型',
                    style: TextStyle(fontWeight: FontWeight.w700, fontSize: 13.5),
                  ),
                  const Spacer(),
                  CartoonStickerPill(preset: themePreset),
                ],
              ),
              const SizedBox(height: 10),
              LayoutBuilder(
                builder: (context, constraints) {
                  const spacing = 8.0;
                  final cols = constraints.maxWidth >= 460 ? 4 : 3;
                  final tileWidth =
                      (constraints.maxWidth - spacing * (cols - 1)) / cols;
                  return Wrap(
                    spacing: spacing,
                    runSpacing: spacing,
                    children: AssetCategory.values.map((cat) {
                      final selected = _category == cat;
                      return SizedBox(
                        width: tileWidth,
                        height: 42,
                        child: Material(
                          color: selected
                              ? cat.accentColor.withValues(alpha: 0.14)
                              : scheme.surface,
                          shape: RoundedSuperellipseBorder(
                            borderRadius: BorderRadius.circular(12),
                            side: BorderSide(
                              color: selected
                                  ? cat.accentColor
                                  : scheme.outline,
                              width: selected ? 1.5 : 1,
                            ),
                          ),
                          clipBehavior: Clip.antiAlias,
                          child: InkWell(
                            onTap: () => setState(() => _category = cat),
                            child: Padding(
                              padding:
                                  const EdgeInsets.symmetric(horizontal: 6),
                              child: Row(
                                mainAxisAlignment: MainAxisAlignment.center,
                                children: [
                                  Icon(
                                    cat.icon,
                                    size: 16,
                                    color: selected
                                        ? cat.accentColor
                                        : cat.accentColor.withValues(alpha: 0.85),
                                  ),
                                  const SizedBox(width: 5),
                                  Flexible(
                                    child: Text(
                                      cat.shortLabel,
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: TextStyle(
                                        fontSize: 12.5,
                                        fontWeight: selected
                                            ? FontWeight.w700
                                            : FontWeight.w500,
                                        color: selected
                                            ? cat.accentColor
                                            : scheme.onSurface,
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ),
                      );
                    }).toList(),
                  );
                },
              ),
              const SizedBox(height: 16),
            ],

            // Basic Info Card
            Card(
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        InkWell(
                          onTap: _pickAppIcon,
                          borderRadius: BorderRadius.circular(14),
                          child: Stack(
                            clipBehavior: Clip.none,
                            children: [
                              AssetAvatar.raw(
                                category: _category,
                                customIconBase64: _customIconBase64,
                                presetIconKey: _presetIconKey,
                                presetIconColorValue: _presetIconColorValue,
                                size: 54,
                                borderRadius: 14,
                              ),
                              Positioned(
                                right: -4,
                                bottom: -4,
                                child: Container(
                                  width: 20,
                                  height: 20,
                                  decoration: BoxDecoration(
                                    color: scheme.primary,
                                    shape: BoxShape.circle,
                                    border: Border.all(
                                      color: scheme.surface,
                                      width: 1.5,
                                    ),
                                  ),
                                  child: const Icon(
                                    Icons.apps_rounded,
                                    size: 11,
                                    color: Colors.white,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: InkWell(
                            onTap: _pickAppIcon,
                            borderRadius: BorderRadius.circular(10),
                            child: Padding(
                              padding: const EdgeInsets.symmetric(vertical: 4),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    _customIconLabel ??
                                        '${_category.shortLabel}默认图标',
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: const TextStyle(
                                      fontWeight: FontWeight.w600,
                                      fontSize: 14,
                                    ),
                                  ),
                                  const SizedBox(height: 2),
                                  Text(
                                    _customIconPackage ?? '点击更换本机应用或简约图标',
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: TextStyle(
                                      fontSize: 12,
                                      color: scheme.onSurfaceVariant,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ),
                        IconButton.filledTonal(
                          tooltip: '选择本机应用或简约图标',
                          onPressed: _pickAppIcon,
                          icon: const Icon(Icons.apps_rounded, size: 20),
                        ),
                        if (hasAnyCustomIcon)
                          IconButton(
                            tooltip: '恢复默认分类图标',
                            onPressed: () => setState(() {
                              _customIconBase64 = null;
                              _customIconPackage = null;
                              _customIconLabel = null;
                              _presetIconKey = null;
                              _presetIconColorValue = null;
                            }),
                            icon: const Icon(Icons.restart_alt_rounded,
                                size: 20),
                          ),
                      ],
                    ),
                    const SizedBox(height: 14),
                    TextFormField(
                      controller: _titleCtrl,
                      decoration: const InputDecoration(
                        labelText: '资产名称 *',
                      ),
                      validator: (v) =>
                          (v == null || v.trim().isEmpty) ? '请输入资产名称' : null,
                    ),
                    const SizedBox(height: 12),
                    TextFormField(
                      controller: _subtitleCtrl,
                      decoration: const InputDecoration(
                        labelText: '副标题 / 简述（可选）',
                      ),
                    ),
                  ],
                ),
              ),
            ),

            const SizedBox(height: 14),

            // Category Specific Card
            Card(
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: _buildCategoryFields(),
              ),
            ),

            const SizedBox(height: 14),

            // Tags, Custom Fields & Notes
            Card(
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      '标签、自定义字段与备注',
                      style:
                          TextStyle(fontWeight: FontWeight.w700, fontSize: 14.5),
                    ),
                    const SizedBox(height: 12),
                    Row(
                      children: [
                        Expanded(
                          child: TextField(
                            controller: _tagInputCtrl,
                            onSubmitted: (_) => _addTag(),
                            decoration: const InputDecoration(
                              labelText: '添加标签',
                            ),
                          ),
                        ),
                        const SizedBox(width: 8),
                        FilledButton.tonal(
                          onPressed: _addTag,
                          child: const Text('添加'),
                        ),
                      ],
                    ),
                    if (_tags.isNotEmpty) ...[
                      const SizedBox(height: 8),
                      Wrap(
                        spacing: 6,
                        runSpacing: 6,
                        children: _tags
                            .map((t) => InputChip(
                                  label: Text('#$t'),
                                  onDeleted: () =>
                                      setState(() => _tags.remove(t)),
                                ))
                            .toList(),
                      ),
                    ],
                    const SizedBox(height: 12),
                    Row(
                      children: [
                        const Expanded(
                          child: Text(
                            '自定义字段 / 参数段',
                            style: TextStyle(fontWeight: FontWeight.w600),
                          ),
                        ),
                        TextButton.icon(
                          onPressed: () => _addCustomFieldDialog(),
                          icon: const Icon(Icons.add_rounded, size: 18),
                          label: const Text('添加字段'),
                        ),
                      ],
                    ),
                    Wrap(
                      spacing: 6,
                      runSpacing: 6,
                      children: const [
                        '会员方案',
                        '续费日期',
                        '登录区服',
                        '登录设备',
                        '绑定邮箱',
                      ]
                          .map(
                            (preset) => ActionChip(
                              visualDensity: VisualDensity.compact,
                              avatar: const Icon(Icons.add_rounded, size: 14),
                              label: Text(
                                preset,
                                style: const TextStyle(fontSize: 12),
                              ),
                              onPressed: () =>
                                  _addCustomFieldDialog(initialLabel: preset),
                            ),
                          )
                          .toList(),
                    ),
                    if (_customFields.isNotEmpty) const SizedBox(height: 6),
                    ..._customFields.map(
                      (cf) => ListTile(
                        dense: true,
                        contentPadding: EdgeInsets.zero,
                        title: Text(cf.label),
                        subtitle: Text(
                          cf.isSensitive ? '••••••（敏感字段）' : cf.value,
                        ),
                        trailing: IconButton(
                          icon: const Icon(Icons.delete_outline_rounded,
                              size: 18),
                          onPressed: () => setState(
                            () => _customFields.removeWhere((e) => e.id == cf.id),
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(height: 10),
                    TextFormField(
                      controller: _notesCtrl,
                      maxLines: 3,
                      decoration: const InputDecoration(
                        labelText: '备注',
                      ),
                    ),
                  ],
                ),
              ),
            ),

            const SizedBox(height: 14),
            Card(
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Container(
                          width: 32,
                          height: 32,
                          decoration: BoxDecoration(
                            color: Theme.of(context)
                                .colorScheme
                                .primary
                                .withValues(alpha: 0.12),
                            borderRadius: BorderRadius.circular(10),
                          ),
                          child: Icon(
                            Icons.photo_library_outlined,
                            size: 18,
                            color: Theme.of(context).colorScheme.primary,
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                '加密图片附件 (${_attachments.length})',
                                style: const TextStyle(
                                  fontWeight: FontWeight.w700,
                                  fontSize: 14.5,
                                ),
                              ),
                              Text(
                                '独立 AES-256-GCM 加密存储，支持打包或分包导出',
                                style: TextStyle(
                                  fontSize: 11.5,
                                  color: Theme.of(context)
                                      .colorScheme
                                      .onSurfaceVariant,
                                ),
                              ),
                            ],
                          ),
                        ),
                        FilledButton.tonalIcon(
                          onPressed: _pickImageAttachment,
                          icon: const Icon(Icons.add_photo_alternate_outlined,
                              size: 18),
                          label: const Text('上传图片'),
                        ),
                      ],
                    ),
                    if (_attachments.isNotEmpty) ...[
                      const SizedBox(height: 12),
                      Wrap(
                        spacing: 10,
                        runSpacing: 10,
                        children: _attachments
                            .map(
                              (att) => EncryptedAttachmentThumb(
                                controller: widget.controller,
                                attachment: att,
                                onDelete: () => setState(() {
                                  _attachments.removeWhere(
                                    (e) => e.id == att.id,
                                  );
                                  _removedAttachmentIds.add(att.id);
                                }),
                              ),
                            )
                            .toList(),
                      ),
                    ],
                  ],
                ),
              ),
            ),

            if (hasOtherItems) ...[
              const SizedBox(height: 14),
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Container(
                            width: 32,
                            height: 32,
                            decoration: BoxDecoration(
                              color: Theme.of(context)
                                  .colorScheme
                                  .primary
                                  .withValues(alpha: 0.12),
                              borderRadius: BorderRadius.circular(10),
                            ),
                            child: Icon(
                              Icons.hub_outlined,
                              size: 18,
                              color: Theme.of(context).colorScheme.primary,
                            ),
                          ),
                          const SizedBox(width: 10),
                          const Expanded(
                            child: Text(
                              '立即建立资产关联（可选）',
                              style: TextStyle(
                                fontWeight: FontWeight.w700,
                                fontSize: 14.5,
                              ),
                            ),
                          ),
                          FilledButton.tonalIcon(
                            onPressed: () async {
                              final picked = await showLinkPickerDialog(
                                context,
                                controller: widget.controller,
                                sourceItemId: widget.editingItem?.id ?? '',
                                sourceTitle: _titleCtrl.text.trim(),
                              );
                              if (picked != null) {
                                setState(() => _pendingLinks.add(picked));
                              }
                            },
                            icon: const Icon(Icons.add_link_rounded, size: 18),
                            label: const Text('选择关联'),
                          ),
                        ],
                      ),
                      const SizedBox(height: 10),
                      if (_pendingLinks.isEmpty)
                        Text(
                          '可在保存时直接绑定手机 eSIM、银行卡或授权邮箱。',
                          style: TextStyle(
                            fontSize: 12.5,
                            color:
                                Theme.of(context).colorScheme.onSurfaceVariant,
                          ),
                        )
                      else
                        ..._pendingLinks.asMap().entries.map((entry) {
                          final idx = entry.key;
                          final p = entry.value;
                          final label = p.customLabel.isNotEmpty
                              ? p.customLabel
                              : p.relationType.forwardLabel;
                          final scheme = Theme.of(context).colorScheme;
                          return Container(
                            margin: const EdgeInsets.only(bottom: 8),
                            padding: const EdgeInsets.fromLTRB(10, 8, 4, 8),
                            decoration: ShapeDecoration(
                              color: scheme.surface,
                              shape: RoundedSuperellipseBorder(
                                borderRadius: BorderRadius.circular(14),
                                side: BorderSide(color: scheme.outline),
                              ),
                            ),
                            child: Row(
                              children: [
                                AssetAvatar(
                                  item: p.targetItem,
                                  size: 36,
                                  borderRadius: 10,
                                ),
                                const SizedBox(width: 10),
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        p.targetItem.title,
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                        style: const TextStyle(
                                          fontWeight: FontWeight.w600,
                                          fontSize: 13.5,
                                        ),
                                      ),
                                      const SizedBox(height: 3),
                                      Wrap(
                                        spacing: 6,
                                        runSpacing: 4,
                                        children: [
                                          Container(
                                            padding: const EdgeInsets.symmetric(
                                              horizontal: 7,
                                              vertical: 2,
                                            ),
                                            decoration: BoxDecoration(
                                              color: scheme.primary
                                                  .withValues(alpha: 0.10),
                                              borderRadius:
                                                  BorderRadius.circular(6),
                                            ),
                                            child: Text(
                                              label,
                                              style: TextStyle(
                                                fontSize: 11,
                                                fontWeight: FontWeight.w600,
                                                color: scheme.primary,
                                              ),
                                            ),
                                          ),
                                          if (p.note.isNotEmpty)
                                            Text(
                                              p.note,
                                              style: TextStyle(
                                                fontSize: 11.5,
                                                color: scheme.onSurfaceVariant,
                                              ),
                                            ),
                                        ],
                                      ),
                                    ],
                                  ),
                                ),
                                IconButton(
                                  icon: const Icon(Icons.close_rounded, size: 18),
                                  onPressed: () => setState(
                                    () => _pendingLinks.removeAt(idx),
                                  ),
                                ),
                              ],
                            ),
                          );
                        }),
                    ],
                  ),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }

  List<({String value, String source})> _collectExistingEmails() {
    final seen = <String>{};
    final out = <({String value, String source})>[];
    for (final item in widget.controller.activeItems) {
      if (item.category == AssetCategory.account) {
        final trimmed = item.accountDetails.email.trim();
        if (trimmed.isNotEmpty && seen.add(trimmed)) {
          out.add((value: trimmed, source: item.title));
        }
      }
    }
    return out;
  }

  List<({String value, String source})> _collectExistingPhones() {
    final seen = <String>{};
    final out = <({String value, String source})>[];
    for (final item in widget.controller.activeItems) {
      if (item.category == AssetCategory.esim) {
        final d = item.esimDetails;
        final trimmed = d.phoneNumber.trim();
        if (trimmed.isNotEmpty && seen.add(trimmed)) {
          out.add((value: trimmed, source: '${item.title} (${d.simType})'));
        }
      }
    }
    for (final item in widget.controller.activeItems) {
      String? phone;
      switch (item.category) {
        case AssetCategory.esim:
          phone = null;
        case AssetCategory.account:
          phone = item.accountDetails.phone;
        case AssetCategory.bankCard:
          phone = item.bankCardDetails.boundPhone;
        case AssetCategory.developerKey:
        case AssetCategory.identityDoc:
        case AssetCategory.certificate:
        case AssetCategory.custom:
          phone = null;
      }
      final trimmed = phone?.trim() ?? '';
      if (trimmed.isNotEmpty && seen.add(trimmed)) {
        out.add((value: trimmed, source: item.title));
      }
    }
    return out;
  }

  List<({String value, String source})> _collectExistingProviders() {
    final seen = <String>{};
    final out = <({String value, String source})>[];
    for (final item in widget.controller.activeItems) {
      if (item.category == AssetCategory.developerKey) {
        final p = item.developerKeyDetails.provider.trim();
        if (p.isNotEmpty && seen.add(p)) {
          out.add((value: p, source: item.title));
        }
      }
    }
    return out;
  }

  Widget? _buildQuickPickSuffix({
    required String title,
    required List<({String value, String source})> options,
    required TextEditingController target,
    IconData icon = Icons.playlist_add_rounded,
  }) {
    if (options.isEmpty) return null;
    return IconButton(
      tooltip: '从已有资产中填入$title',
      icon: Icon(icon, size: 20),
      onPressed: () async {
        final picked = await showModalBottomSheet<String>(
          context: context,
          showDragHandle: true,
          builder: (ctx) => SafeArea(
            child: ListView(
              shrinkWrap: true,
              padding: const EdgeInsets.fromLTRB(16, 4, 16, 20),
              children: [
                Text(
                  '选择已有$title',
                  style: const TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 10),
                ...options.map(
                  (opt) => ListTile(
                    contentPadding: const EdgeInsets.symmetric(horizontal: 6),
                    leading: Icon(icon, size: 20),
                    title: Text(
                      opt.value,
                      style: const TextStyle(fontWeight: FontWeight.w600),
                    ),
                    subtitle: Text('来自「${opt.source}」'),
                    onTap: () => Navigator.of(ctx).pop(opt.value),
                  ),
                ),
              ],
            ),
          ),
        );
        if (picked != null && mounted) {
          setState(() => target.text = picked);
        }
      },
    );
  }

  Widget _buildPasswordAuditHint(String password, List<String> contextTokens) {
    if (password.isEmpty) return const SizedBox.shrink();
    final analysis = PasswordGenerator.analyzeStrength(
      password,
      contextTokens: contextTokens
          .where((t) => t.trim().isNotEmpty)
          .toList(growable: false),
    );
    final Color color;
    switch (analysis.strength) {
      case PasswordStrength.weak:
        color = PrismColors.roseAccent;
      case PasswordStrength.fair:
        color = PrismColors.amberAccent;
      case PasswordStrength.strong:
        color = PrismColors.cyanAccent;
      case PasswordStrength.veryStrong:
        color = PrismColors.emeraldAccent;
    }
    final detail = analysis.findings.isNotEmpty
        ? analysis.findings.join(' · ')
        : analysis.hint;
    return Padding(
      padding: const EdgeInsets.only(top: 6, left: 4),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
            decoration: BoxDecoration(
              color: color.withValues(alpha: 0.14),
              borderRadius: BorderRadius.circular(999),
            ),
            child: Text(
              analysis.strength.label,
              style: TextStyle(
                fontSize: 11,
                fontWeight: FontWeight.w700,
                color: color,
              ),
            ),
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              detail,
              style: TextStyle(
                fontSize: 11.5,
                color: color,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildOtherParamsSection(List<Widget> children) {
    return Padding(
      padding: const EdgeInsets.only(top: 10),
      child: Theme(
        data: Theme.of(context).copyWith(dividerColor: Colors.transparent),
        child: ExpansionTile(
          tilePadding: EdgeInsets.zero,
          childrenPadding: const EdgeInsets.only(top: 6),
          initiallyExpanded: false,
          title: const Text(
            '其他参数',
            style: TextStyle(fontWeight: FontWeight.w700, fontSize: 13.5),
          ),
          children: children,
        ),
      ),
    );
  }

  Widget _buildCategoryFields() {
    switch (_category) {
      case AssetCategory.account:
        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text('账号与安全字段',
                style: TextStyle(fontWeight: FontWeight.w700, fontSize: 14.5)),
            const SizedBox(height: 12),
            TextFormField(
              controller: _accUserCtrl,
              decoration: const InputDecoration(labelText: '用户名 / ID'),
            ),
            const SizedBox(height: 10),
            TextFormField(
              controller: _accEmailCtrl,
              keyboardType: TextInputType.emailAddress,
              decoration: InputDecoration(
                labelText: '绑定邮箱',
                suffixIcon: _buildQuickPickSuffix(
                  title: '邮箱',
                  options: _collectExistingEmails(),
                  target: _accEmailCtrl,
                  icon: Icons.alternate_email_rounded,
                ),
              ),
            ),
            const SizedBox(height: 10),
            TextFormField(
              controller: _accPhoneCtrl,
              keyboardType: TextInputType.phone,
              decoration: InputDecoration(
                labelText: '绑定手机号',
                suffixIcon: _buildQuickPickSuffix(
                  title: '手机号',
                  options: _collectExistingPhones(),
                  target: _accPhoneCtrl,
                  icon: Icons.phone_iphone_rounded,
                ),
              ),
            ),
            const SizedBox(height: 10),
            TextFormField(
              controller: _accPassCtrl,
              onChanged: (_) => setState(() {}),
              decoration: InputDecoration(
                labelText: '密码',
                suffixIcon: IconButton(
                  tooltip: '生成强密码',
                  onPressed: () async {
                    final generated = await showPasswordGeneratorSheet(context);
                    if (generated != null) {
                      setState(() => _accPassCtrl.text = generated);
                    }
                  },
                  icon: const Icon(Icons.auto_fix_high_rounded),
                ),
              ),
            ),
            _buildPasswordAuditHint(
              _accPassCtrl.text,
              [
                _titleCtrl.text,
                _subtitleCtrl.text,
                _accUserCtrl.text,
                _accEmailCtrl.text,
                _accPhoneCtrl.text,
                _accSiteCtrl.text,
              ],
            ),
            const SizedBox(height: 10),
            TextFormField(
              controller: _accTotpCtrl,
              decoration: InputDecoration(
                labelText: '2FA TOTP 密钥 / otpauth:// 链接',
                suffixIcon: IconButton(
                  tooltip: '扫描或识别 2FA 二维码',
                  onPressed: () => _scanQrInto(_accTotpCtrl),
                  icon: const Icon(Icons.qr_code_scanner_rounded),
                ),
              ),
            ),
            _buildOtherParamsSection([
              TextFormField(
                controller: _accSiteCtrl,
                decoration: const InputDecoration(labelText: '登录网址 (URL)'),
              ),
              const SizedBox(height: 10),
              TextFormField(
                controller: _accLoginMethodCtrl,
                decoration: const InputDecoration(labelText: '登录方式'),
              ),
              const SizedBox(height: 10),
              TextFormField(
                controller: _accRecoveryCtrl,
                maxLines: 2,
                decoration: const InputDecoration(labelText: '恢复备用码'),
              ),
              const SizedBox(height: 10),
              Row(
                children: [
                  Expanded(
                    child: TextFormField(
                      controller: _accAppNameCtrl,
                      decoration: const InputDecoration(labelText: '应用 / 平台名称'),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: TextFormField(
                      controller: _accRegionCtrl,
                      decoration: const InputDecoration(labelText: '区域 / 区服'),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 10),
              TextFormField(
                controller: _accOauthCtrl,
                decoration: const InputDecoration(labelText: '第三方登录方式'),
              ),
              const SizedBox(height: 10),
              Row(
                children: [
                  Expanded(
                    child: TextFormField(
                      controller: _accSubCtrl,
                      decoration: const InputDecoration(labelText: '会员订阅方案'),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: TextFormField(
                      controller: _accRenewalCtrl,
                      decoration: const InputDecoration(labelText: '续费日期'),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 10),
              TextFormField(
                controller: _accDeviceCtrl,
                decoration: const InputDecoration(labelText: '登录设备备注'),
              ),
            ]),
          ],
        );

      case AssetCategory.bankCard:
        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text('银行卡信息',
                style: TextStyle(fontWeight: FontWeight.w700, fontSize: 14.5)),
            const SizedBox(height: 12),
            TextFormField(
              controller: _cardBankCtrl,
              decoration: const InputDecoration(labelText: '发卡行 / 机构名称'),
            ),
            const SizedBox(height: 10),
            TextFormField(
              controller: _cardNumberCtrl,
              keyboardType: TextInputType.number,
              onChanged: (v) {
                final detected = CardUtils.detectNetwork(v);
                if (detected != '其他') {
                  setState(() => _cardNetwork = detected);
                }
              },
              decoration: InputDecoration(
                labelText: '卡号',
                helperText: _cardNumberCtrl.text.trim().length >= 12
                    ? (CardUtils.isValidLuhn(_cardNumberCtrl.text)
                        ? 'Luhn 校验通过 · 识别为 $_cardNetwork'
                        : '提示：卡号未通过 Luhn 校验（若是虚拟卡号可忽略）')
                    : null,
              ),
            ),
            const SizedBox(height: 10),
            TextFormField(
              controller: _cardHolderCtrl,
              decoration: const InputDecoration(labelText: '持卡人姓名'),
            ),
            const SizedBox(height: 10),
            Row(
              children: [
                Expanded(
                  child: TextFormField(
                    controller: _cardExpiryCtrl,
                    decoration: const InputDecoration(
                      labelText: '有效期 (MM/YY)',
                      hintText: '09/28',
                    ),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: TextFormField(
                    controller: _cardCvvCtrl,
                    keyboardType: TextInputType.number,
                    decoration: const InputDecoration(labelText: 'CVV / CVC'),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 10),
            Row(
              children: [
                Expanded(
                  child: DropdownButtonFormField<String>(
                    initialValue: _cardType,
                    decoration: const InputDecoration(labelText: '卡类型'),
                    items: const ['借记卡', '信用卡', '虚拟卡', '预付卡']
                        .map((e) => DropdownMenuItem(value: e, child: Text(e)))
                        .toList(),
                    onChanged: (v) =>
                        setState(() => _cardType = v ?? '借记卡'),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: DropdownButtonFormField<String>(
                    initialValue: _cardNetwork,
                    decoration: const InputDecoration(labelText: '卡组织'),
                    items: const [
                      'Visa',
                      'Mastercard',
                      'UnionPay 银联',
                      'Amex',
                      'JCB',
                      'Discover',
                      '其他',
                    ]
                        .map((e) => DropdownMenuItem(value: e, child: Text(e)))
                        .toList(),
                    onChanged: (v) =>
                        setState(() => _cardNetwork = v ?? 'Visa'),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            const Text(
              '卡面外观',
              style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600),
            ),
            const SizedBox(height: 8),
            SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: Row(
                children: [
                  ChoiceChip(
                    showCheckmark: false,
                    label: const Text('自动识别'),
                    selected: _cardStyleKey.isEmpty,
                    onSelected: (_) => setState(() => _cardStyleKey = ''),
                  ),
                  const SizedBox(width: 8),
                  ...BankCardStyles.presets.map(
                    (preset) => Padding(
                      padding: const EdgeInsets.only(right: 8),
                      child: ChoiceChip(
                        showCheckmark: false,
                        avatar: Container(
                          width: 14,
                          height: 14,
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            gradient: LinearGradient(colors: preset.colors),
                          ),
                        ),
                        label: Text(preset.label),
                        selected: _cardStyleKey == preset.key,
                        onSelected: (_) =>
                            setState(() => _cardStyleKey = preset.key),
                      ),
                    ),
                  ),
                  ChoiceChip(
                    showCheckmark: false,
                    avatar: const Icon(Icons.palette_outlined, size: 16),
                    label: const Text('自定义配色'),
                    selected: _cardStyleKey == 'custom_color',
                    onSelected: (_) => setState(() {
                      _cardStyleKey = 'custom_color';
                      _customCardColorValue ??=
                          BankCardStyles.customColorChoices.first;
                    }),
                  ),
                  const SizedBox(width: 8),
                  ChoiceChip(
                    showCheckmark: false,
                    avatar: const Icon(Icons.image_outlined, size: 16),
                    label: const Text('自定义图片'),
                    selected: _cardStyleKey == 'custom_image',
                    onSelected: (_) async {
                      final picked = await FilePicker.pickFile(
                        dialogTitle: '选择银行卡自定义卡面图片',
                        type: FileType.image,
                      );
                      if (picked == null || !mounted) return;
                      final bytes = await picked.readAsBytes();
                      if (bytes.isEmpty || !mounted) return;
                      if (bytes.length > 2 * 1024 * 1024) {
                        ScaffoldMessenger.of(context).showSnackBar(
                          const SnackBar(content: Text('卡面图片建议小于 2MB')),
                        );
                        return;
                      }
                      setState(() {
                        _cardStyleKey = 'custom_image';
                        _customCardImageBase64 = base64Encode(bytes);
                      });
                    },
                  ),
                ],
              ),
            ),
            if (_cardStyleKey == 'custom_color') ...[
              const SizedBox(height: 10),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: BankCardStyles.customColorChoices.map((colorVal) {
                  final selected = _customCardColorValue == colorVal;
                  final c = Color(colorVal);
                  return InkWell(
                    borderRadius: BorderRadius.circular(18),
                    onTap: () =>
                        setState(() => _customCardColorValue = colorVal),
                    child: Container(
                      width: 28,
                      height: 28,
                      decoration: BoxDecoration(
                        color: c,
                        shape: BoxShape.circle,
                        border: Border.all(
                          color: selected
                              ? Theme.of(context).colorScheme.onSurface
                              : Colors.white.withValues(alpha: 0.7),
                          width: selected ? 2.4 : 1.2,
                        ),
                      ),
                      child: selected
                          ? const Icon(
                              Icons.check_rounded,
                              size: 16,
                              color: Colors.white,
                            )
                          : null,
                    ),
                  );
                }).toList(),
              ),
            ],
            if (_cardStyleKey == 'custom_image' &&
                _customCardImageBase64 != null) ...[
              const SizedBox(height: 10),
              ClipRRect(
                borderRadius: BorderRadius.circular(12),
                child: SizedBox(
                  height: 76,
                  width: double.infinity,
                  child: Stack(
                    fit: StackFit.expand,
                    children: [
                      Image.memory(
                        base64Decode(_customCardImageBase64!),
                        fit: BoxFit.cover,
                      ),
                      Positioned(
                        right: 6,
                        top: 6,
                        child: IconButton.filledTonal(
                          visualDensity: VisualDensity.compact,
                          onPressed: () => setState(() {
                            _customCardImageBase64 = null;
                            _cardStyleKey = '';
                          }),
                          icon: const Icon(Icons.close_rounded, size: 16),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ],
            _buildOtherParamsSection([
              Row(
                children: [
                  Expanded(
                    child: TextFormField(
                      controller: _cardCurrencyCtrl,
                      decoration: const InputDecoration(labelText: '币种'),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: TextFormField(
                      controller: _cardPinCtrl,
                      keyboardType: TextInputType.number,
                      decoration: const InputDecoration(labelText: '取现/交易 PIN'),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 10),
              Row(
                children: [
                  Expanded(
                    child: TextFormField(
                      controller: _cardStmtDayCtrl,
                      decoration: const InputDecoration(labelText: '账单日'),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: TextFormField(
                      controller: _cardDueDayCtrl,
                      decoration: const InputDecoration(labelText: '还款日'),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 10),
              TextFormField(
                controller: _cardPhoneCtrl,
                keyboardType: TextInputType.phone,
                decoration: InputDecoration(
                  labelText: '银行预留手机号',
                  suffixIcon: _buildQuickPickSuffix(
                    title: '手机号',
                    options: _collectExistingPhones(),
                    target: _cardPhoneCtrl,
                    icon: Icons.phone_iphone_rounded,
                  ),
                ),
              ),
              const SizedBox(height: 10),
              TextFormField(
                controller: _cardBillingCtrl,
                decoration: const InputDecoration(labelText: '账单地址'),
              ),
            ]),
          ],
        );

      case AssetCategory.esim:
        final isEsim = _esimSimType == 'eSIM';
        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text('SIM 卡与保号信息',
                style: TextStyle(fontWeight: FontWeight.w700, fontSize: 14.5)),
            const SizedBox(height: 12),
            SegmentedButton<String>(
              segments: const [
                ButtonSegment<String>(
                  value: '普通 SIM',
                  icon: Icon(Icons.sim_card_outlined, size: 17),
                  label: Text('普通 SIM'),
                ),
                ButtonSegment<String>(
                  value: 'eSIM',
                  icon: Icon(Icons.sim_card_download_outlined, size: 17),
                  label: Text('eSIM'),
                ),
              ],
              selected: <String>{_esimSimType},
              onSelectionChanged: (selection) {
                if (selection.isNotEmpty) {
                  setState(() => _esimSimType = selection.first);
                }
              },
            ),
            const SizedBox(height: 12),
            Row(
              children: [
                Expanded(
                  child: TextFormField(
                    controller: _esimProviderCtrl,
                    decoration: const InputDecoration(labelText: '运营商名称'),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: DropdownButtonFormField<String>(
                    initialValue: _esimStatus,
                    decoration: const InputDecoration(labelText: '状态'),
                    items: const ['使用中', '待激活', '停机保号', '已失效']
                        .map((e) => DropdownMenuItem(value: e, child: Text(e)))
                        .toList(),
                    onChanged: (v) => setState(() => _esimStatus = v ?? '使用中'),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 10),
            Row(
              children: [
                Expanded(
                  child: TextFormField(
                    controller: _esimPhoneCtrl,
                    decoration: const InputDecoration(labelText: '手机号码'),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: TextFormField(
                    controller: _esimRegionCtrl,
                    decoration: const InputDecoration(labelText: '国家 / 地区'),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 10),
            TextFormField(
              controller: _esimIccidCtrl,
              decoration: const InputDecoration(labelText: 'ICCID'),
            ),
            _buildOtherParamsSection([
              if (isEsim) ...[
                TextFormField(
                  controller: _esimEidCtrl,
                  decoration: const InputDecoration(labelText: 'EID（所属设备）'),
                ),
                const SizedBox(height: 12),
                TextFormField(
                  controller: _esimLpaCtrl,
                  decoration: InputDecoration(
                    labelText: 'LPA 字符串 (LPA:1\$SM-DP+\$激活码)',
                    suffixIcon: IconButton(
                      tooltip: '扫描或识别 eSIM 二维码',
                      onPressed: () =>
                          _scanQrInto(_esimLpaCtrl, parseLpaAfter: true),
                      icon: const Icon(Icons.qr_code_scanner_rounded),
                    ),
                  ),
                ),
                const SizedBox(height: 8),
                Wrap(
                  spacing: 8,
                  runSpacing: 6,
                  children: [
                    OutlinedButton.icon(
                      onPressed: _parseLpa,
                      icon: const Icon(Icons.call_split_rounded, size: 17),
                      label: const Text('解析 LPA 填充下方'),
                    ),
                    OutlinedButton.icon(
                      onPressed: _buildLpa,
                      icon: const Icon(Icons.merge_rounded, size: 17),
                      label: const Text('合成 LPA 字符串'),
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                TextFormField(
                  controller: _esimSmdpCtrl,
                  decoration: const InputDecoration(labelText: 'SM-DP+ 服务器地址'),
                ),
                const SizedBox(height: 10),
                TextFormField(
                  controller: _esimActCtrl,
                  decoration:
                      const InputDecoration(labelText: '激活码 (Matching ID)'),
                ),
                const SizedBox(height: 10),
                TextFormField(
                  controller: _esimConfCtrl,
                  decoration: const InputDecoration(labelText: '确认码（可选）'),
                ),
                const SizedBox(height: 10),
              ],
              Row(
                children: [
                  Expanded(
                    child: TextFormField(
                      controller: _esimPinCtrl,
                      decoration: const InputDecoration(labelText: 'PIN 码'),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: TextFormField(
                      controller: _esimPukCtrl,
                      decoration: const InputDecoration(labelText: 'PUK 码'),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 10),
              TextFormField(
                controller: _esimPlanCtrl,
                decoration: const InputDecoration(labelText: '套餐与资费说明'),
              ),
              const SizedBox(height: 10),
              TextFormField(
                controller: _esimRuleCtrl,
                decoration: const InputDecoration(labelText: '保号规则'),
              ),
              const SizedBox(height: 10),
              Row(
                children: [
                  Expanded(
                    child: TextFormField(
                      controller: _esimExpiryCtrl,
                      decoration: InputDecoration(
                        labelText: '保号截止日期 (YYYY-MM-DD)',
                        suffixIcon: IconButton(
                          onPressed: () => _pickDateInto(_esimExpiryCtrl),
                          icon:
                              const Icon(Icons.calendar_today_rounded, size: 18),
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 10),
                  SizedBox(
                    width: 120,
                    child: TextFormField(
                      controller: _esimCycleDaysCtrl,
                      keyboardType: TextInputType.number,
                      decoration: const InputDecoration(labelText: '保号周期(天)'),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 10),
              TextFormField(
                controller: _esimLastCheckCtrl,
                decoration: InputDecoration(
                  labelText: '上次保号日期 (YYYY-MM-DD)',
                  suffixIcon: IconButton(
                    onPressed: () => _pickDateInto(_esimLastCheckCtrl),
                    icon: const Icon(Icons.calendar_today_rounded, size: 18),
                  ),
                ),
              ),
            ]),
          ],
        );

      case AssetCategory.developerKey:
        const baseKeyTypes = [
          'API Key / Token',
          'SSH 私钥',
          '云服务 AK/SK',
          '环境变量 / .env',
          'Webhook Secret',
          'TLS 证书 / 私钥',
          '数据库 DSN',
          'GPG 密钥',
        ];
        final keyTypeOptions = baseKeyTypes.contains(_devKeyType)
            ? baseKeyTypes
            : [...baseKeyTypes, _devKeyType];
        const baseEnvs = ['Production', 'Staging', 'Development', 'Local'];
        final envOptions =
            baseEnvs.contains(_devEnv) ? baseEnvs : [...baseEnvs, _devEnv];

        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text('开发者密钥与配置字段',
                style: TextStyle(fontWeight: FontWeight.w700, fontSize: 14.5)),
            const SizedBox(height: 12),
            Row(
              children: [
                Expanded(
                  child: DropdownButtonFormField<String>(
                    initialValue: _devKeyType,
                    decoration: const InputDecoration(labelText: '密钥类型'),
                    items: keyTypeOptions
                        .map((e) => DropdownMenuItem(value: e, child: Text(e)))
                        .toList(),
                    onChanged: (v) {
                      if (v != null) setState(() => _devKeyType = v);
                    },
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: DropdownButtonFormField<String>(
                    initialValue: _devEnv,
                    decoration: const InputDecoration(labelText: '运行环境'),
                    items: envOptions
                        .map((e) => DropdownMenuItem(value: e, child: Text(e)))
                        .toList(),
                    onChanged: (v) {
                      if (v != null) setState(() => _devEnv = v);
                    },
                  ),
                ),
              ],
            ),
            const SizedBox(height: 10),
            TextFormField(
              controller: _devProviderCtrl,
              decoration: InputDecoration(
                labelText: '平台 / 服务商（如：GitHub / 阿里云 / OpenAI）',
                suffixIcon: _buildQuickPickSuffix(
                  title: '平台 / 服务商',
                  options: _collectExistingProviders(),
                  target: _devProviderCtrl,
                  icon: Icons.dns_outlined,
                ),
              ),
            ),
            const SizedBox(height: 10),
            TextFormField(
              controller: _devAccessKeyIdCtrl,
              style: const TextStyle(fontFamily: 'monospace', fontSize: 13.5),
              decoration: const InputDecoration(
                labelText: 'Access Key ID / 指纹',
              ),
            ),
            const SizedBox(height: 10),
            TextFormField(
              controller: _devSecretKeyCtrl,
              maxLines: 4,
              style: const TextStyle(fontFamily: 'monospace', fontSize: 13.5),
              decoration: InputDecoration(
                labelText: 'Secret / 私钥 / Token',
                alignLabelWithHint: true,
                suffixIcon: IconButton(
                  tooltip: '生成随机密钥',
                  onPressed: () async {
                    final generated = await showPasswordGeneratorSheet(context);
                    if (generated != null) {
                      setState(() => _devSecretKeyCtrl.text = generated);
                    }
                  },
                  icon: const Icon(Icons.auto_fix_high_rounded),
                ),
              ),
            ),
            _buildOtherParamsSection([
              TextFormField(
                controller: _devEndpointCtrl,
                decoration: const InputDecoration(
                  labelText: 'Endpoint / Host / DSN',
                ),
              ),
              const SizedBox(height: 10),
              TextFormField(
                controller: _devPublicKeyCtrl,
                maxLines: 2,
                style: const TextStyle(fontFamily: 'monospace', fontSize: 13.5),
                decoration: const InputDecoration(
                  labelText: '公钥 / Public Key（可选）',
                  alignLabelWithHint: true,
                ),
              ),
              const SizedBox(height: 10),
              TextFormField(
                controller: _devPassphraseCtrl,
                onChanged: (_) => setState(() {}),
                decoration: InputDecoration(
                  labelText: '私钥口令 / Passphrase（可选）',
                  suffixIcon: IconButton(
                    tooltip: '生成强口令',
                    onPressed: () async {
                      final generated =
                          await showPasswordGeneratorSheet(context);
                      if (generated != null) {
                        setState(() => _devPassphraseCtrl.text = generated);
                      }
                    },
                    icon: const Icon(Icons.auto_fix_high_rounded),
                  ),
                ),
              ),
              _buildPasswordAuditHint(
                _devPassphraseCtrl.text,
                [
                  _titleCtrl.text,
                  _subtitleCtrl.text,
                  _devProviderCtrl.text,
                  _devEndpointCtrl.text,
                  _devAccessKeyIdCtrl.text,
                  _devKeyType,
                ],
              ),
              const SizedBox(height: 10),
              TextFormField(
                controller: _devScopesCtrl,
                decoration: const InputDecoration(
                  labelText: '权限范围 (Scopes)',
                ),
              ),
              const SizedBox(height: 10),
              TextFormField(
                controller: _devExpiresAtCtrl,
                decoration: InputDecoration(
                  labelText: '到期 / 轮换日期 (YYYY-MM-DD)',
                  suffixIcon: IconButton(
                    tooltip: '选择日期',
                    onPressed: () => _pickDateInto(_devExpiresAtCtrl),
                    icon: const Icon(Icons.calendar_today_outlined),
                  ),
                ),
              ),
            ]),
          ],
        );

      case AssetCategory.identityDoc:
        const baseDocTypes = [
          '身份证',
          '护照',
          '驾驶证',
          '港澳通行证',
          '台湾通行证',
          '居住证 / 签证',
          '社保卡 / 医保卡',
          '其他证件',
        ];
        final docTypeOptions = baseDocTypes.contains(_docType)
            ? baseDocTypes
            : [...baseDocTypes, _docType];
        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text('证件与卡证字段',
                style: TextStyle(fontWeight: FontWeight.w700, fontSize: 14.5)),
            const SizedBox(height: 12),
            DropdownButtonFormField<String>(
              initialValue: _docType,
              decoration: const InputDecoration(labelText: '证件类型'),
              items: docTypeOptions
                  .map((e) => DropdownMenuItem(value: e, child: Text(e)))
                  .toList(),
              onChanged: (v) {
                if (v != null) setState(() => _docType = v);
              },
            ),
            const SizedBox(height: 10),
            TextFormField(
              controller: _docHolderCtrl,
              decoration: const InputDecoration(labelText: '持证人姓名'),
            ),
            const SizedBox(height: 10),
            TextFormField(
              controller: _docNumberCtrl,
              style: const TextStyle(fontFamily: 'monospace', fontSize: 13.5),
              decoration: const InputDecoration(labelText: '证件号码'),
            ),
            const SizedBox(height: 10),
            TextFormField(
              controller: _docExpiryDateCtrl,
              decoration: InputDecoration(
                labelText: '有效期至',
                suffixIcon: IconButton(
                  tooltip: '选择日期',
                  onPressed: () => _pickDateInto(_docExpiryDateCtrl),
                  icon: const Icon(Icons.calendar_today_outlined),
                ),
              ),
            ),
            _buildOtherParamsSection([
              Row(
                children: [
                  Expanded(
                    child: TextFormField(
                      controller: _docNationalityCtrl,
                      decoration: const InputDecoration(labelText: '签发国家 / 地区'),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: TextFormField(
                      controller: _docAuthorityCtrl,
                      decoration: const InputDecoration(labelText: '签发机关'),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 10),
              TextFormField(
                controller: _docIssueDateCtrl,
                decoration: InputDecoration(
                  labelText: '签发日期',
                  suffixIcon: IconButton(
                    tooltip: '选择日期',
                    onPressed: () => _pickDateInto(_docIssueDateCtrl),
                    icon: const Icon(Icons.calendar_today_outlined),
                  ),
                ),
              ),
              const SizedBox(height: 10),
              TextFormField(
                controller: _docAddressCtrl,
                decoration: const InputDecoration(labelText: '证件地址 / 备注'),
              ),
            ]),
          ],
        );

      case AssetCategory.certificate:
        const baseCertTypes = [
          '职业资格证',
          '学历学位证',
          'SSL/TLS 证书',
          '软件授权许可',
          '荣誉 / 获奖证书',
          '其他证书',
        ];
        final certTypeOptions = baseCertTypes.contains(_certType)
            ? baseCertTypes
            : [...baseCertTypes, _certType];
        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text('证书与资质字段',
                style: TextStyle(fontWeight: FontWeight.w700, fontSize: 14.5)),
            const SizedBox(height: 12),
            DropdownButtonFormField<String>(
              initialValue: _certType,
              decoration: const InputDecoration(labelText: '证书类型'),
              items: certTypeOptions
                  .map((e) => DropdownMenuItem(value: e, child: Text(e)))
                  .toList(),
              onChanged: (v) {
                if (v != null) setState(() => _certType = v);
              },
            ),
            const SizedBox(height: 10),
            TextFormField(
              controller: _certHolderCtrl,
              decoration: const InputDecoration(labelText: '持有人 / 主体'),
            ),
            const SizedBox(height: 10),
            TextFormField(
              controller: _certNumberCtrl,
              style: const TextStyle(fontFamily: 'monospace', fontSize: 13.5),
              decoration: const InputDecoration(labelText: '证书编号'),
            ),
            const SizedBox(height: 10),
            TextFormField(
              controller: _certExpiryDateCtrl,
              decoration: InputDecoration(
                labelText: '有效期至',
                suffixIcon: IconButton(
                  tooltip: '选择日期',
                  onPressed: () => _pickDateInto(_certExpiryDateCtrl),
                  icon: const Icon(Icons.calendar_today_outlined),
                ),
              ),
            ),
            _buildOtherParamsSection([
              TextFormField(
                controller: _certIssuerCtrl,
                decoration: const InputDecoration(labelText: '颁发机构'),
              ),
              const SizedBox(height: 10),
              TextFormField(
                controller: _certIssueDateCtrl,
                decoration: InputDecoration(
                  labelText: '颁发日期',
                  suffixIcon: IconButton(
                    tooltip: '选择日期',
                    onPressed: () => _pickDateInto(_certIssueDateCtrl),
                    icon: const Icon(Icons.calendar_today_outlined),
                  ),
                ),
              ),
              const SizedBox(height: 10),
              TextFormField(
                controller: _certVerifyUrlCtrl,
                decoration: const InputDecoration(labelText: '核验网址 (URL)'),
              ),
            ]),
          ],
        );

      case AssetCategory.custom:
        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text('自定义资产字段',
                style: TextStyle(fontWeight: FontWeight.w700, fontSize: 14.5)),
            const SizedBox(height: 12),
            TextFormField(
              controller: _cusTypeCtrl,
              decoration:
                  const InputDecoration(labelText: '资产类型（如：服务器 / 密钥 / 证件）'),
            ),
            const SizedBox(height: 10),
            TextFormField(
              controller: _cusIdCtrl,
              decoration: const InputDecoration(labelText: '标识 / IP / 编号'),
            ),
            const SizedBox(height: 10),
            TextFormField(
              controller: _cusSecretCtrl,
              maxLines: 2,
              decoration: const InputDecoration(labelText: '密钥 / Token / 敏感内容'),
            ),
            const SizedBox(height: 10),
            TextFormField(
              controller: _cusExpiryCtrl,
              decoration: const InputDecoration(labelText: '到期时间（可选）'),
            ),
          ],
        );
    }
  }
}

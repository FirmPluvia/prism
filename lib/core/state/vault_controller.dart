import 'dart:async';
import 'dart:convert';
import 'dart:typed_data';

import 'package:archive/archive.dart';
import 'package:material_ui/material_ui.dart';
import 'package:prism_ui/prism_ui.dart' as pui show LiquidGlassQuality;
import 'package:uuid/uuid.dart';

import '../crypto/password_generator.dart';
import '../crypto/vault_crypto.dart';
import '../models/asset_category.dart';
import '../models/asset_link.dart';
import '../models/vault_document.dart';
import '../models/vault_item.dart';
import '../services/autofill_bridge_service.dart';
import '../services/device_security_service.dart';
import '../services/expiry_notification_service.dart';
import '../storage/vault_storage.dart';
import '../sync/vault_merger.dart';
import '../utils/card_utils.dart';
import '../utils/esim_utils.dart';
import '../utils/sample_data.dart';

class PasswordAuditEntry {
  final VaultItem item;
  final PasswordAnalysis analysis;

  const PasswordAuditEntry({
    required this.item,
    required this.analysis,
  });
}

class VaultController extends ChangeNotifier {
  final VaultStorage _storage;
  final VaultCrypto _crypto;
  final DeviceSecurityService _securityService;
  final Uuid _uuid = const Uuid();

  VaultController({
    VaultStorage? storage,
    VaultCrypto? crypto,
    DeviceSecurityService? securityService,
  })  : _storage = storage ?? createVaultStorage(),
        _crypto = crypto ?? const VaultCrypto(),
        _securityService = securityService ?? DeviceSecurityService.instance;

  bool _initialized = false;
  bool _hasLocalVault = false;
  bool _isUnlocked = false;
  bool _isBusy = false;
  bool _privacyMaskEnabled = true;
  bool _biometricAvailable = false;
  bool _biometricEnabled = false;
  bool _suppressAutoBiometric = false;
  bool _pendingBiometricPrompt = false;

  AppPreferences _prefs = const AppPreferences();
  VaultDocument? _document;
  String? _masterPassword;
  List<int>? _configSalt;
  int _configIterations = VaultCrypto.defaultIterations;
  DateTime? _pausedAt;
  final Map<String, Uint8List> _attachmentCache = <String, Uint8List>{};

  bool get initialized => _initialized;
  bool get hasLocalVault => _hasLocalVault;
  bool get isUnlocked => _isUnlocked;
  bool get isBusy => _isBusy;
  bool get privacyMaskEnabled => _privacyMaskEnabled;
  bool get biometricAvailable => _biometricAvailable;
  bool get biometricEnabled => _biometricEnabled;
  bool get suppressAutoBiometric => _suppressAutoBiometric;
  bool get pendingBiometricPrompt => _pendingBiometricPrompt;

  void clearPendingBiometricPrompt() {
    _pendingBiometricPrompt = false;
  }

  AppPreferences get prefs => _prefs;
  ThemeMode get themeMode {
    switch (_prefs.theme) {
      case AppThemePreference.light:
        return ThemeMode.light;
      case AppThemePreference.system:
        return ThemeMode.system;
      case AppThemePreference.dark:
        return ThemeMode.dark;
    }
  }

  pui.LiquidGlassQuality? get liquidGlassQuality => switch (_prefs.liquidGlass) {
        LiquidGlassPreference.off => null,
        LiquidGlassPreference.standard => pui.LiquidGlassQuality.standard,
        LiquidGlassPreference.ultra => pui.LiquidGlassQuality.ultra,
      };

  VaultDocument? get document => _document;
  List<VaultItem> get activeItems => _document?.activeItems ?? const [];
  List<AssetLink> get activeLinks => _document?.activeLinks ?? const [];

  Future<void> init() async {
    _prefs = await _storage.readAppPrefs();
    _hasLocalVault = await _storage.hasVault();
    _privacyMaskEnabled = _prefs.defaultPrivacyMask;
    final availability = await _securityService.checkBiometricAvailability();
    _biometricAvailable = availability.available;
    _biometricEnabled = _biometricAvailable &&
        _hasLocalVault &&
        await _securityService.hasBiometricSecret();
    await _securityService.setScreenProtection(_prefs.preventScreenshots);
    _initialized = true;
    notifyListeners();
  }

  void togglePrivacyMask() {
    _privacyMaskEnabled = !_privacyMaskEnabled;
    notifyListeners();
  }

  Future<void> updatePreferences(AppPreferences next) async {
    final screenChanged = next.preventScreenshots != _prefs.preventScreenshots;
    _prefs = next;
    await _storage.writeAppPrefs(next);
    if (screenChanged) {
      await _securityService.setScreenProtection(next.preventScreenshots);
    }
    notifyListeners();
  }

  void onAppPaused() {
    if (_isUnlocked) {
      _pausedAt = DateTime.now();
    }
  }

  void onAppResumed() {
    final paused = _pausedAt;
    _pausedAt = null;
    if (!_isUnlocked || paused == null) return;
    if (_prefs.autoLockMinutes <= 0) return;
    final elapsed = DateTime.now().difference(paused);
    if (elapsed.inMinutes >= _prefs.autoLockMinutes) {
      lock(manual: false);
    }
  }

  Future<void> createVault(
    String masterPassword, {
    bool loadSample = false,
  }) async {
    _setBusy(true);
    try {
      final deviceId = await _storage.getOrCreateDeviceId();
      final doc = loadSample
          ? SampleVaultData.build(deviceId: deviceId)
          : VaultDocument.empty(deviceId: deviceId);

      final encrypted = await _crypto.encryptVault(
        doc.toJsonString(),
        masterPassword,
        revision: doc.revision,
        deviceId: doc.deviceId,
        updatedAt: doc.updatedAt,
      );
      await _storage.writeEncryptedVault(encrypted);

      final decrypted = await _crypto.decryptVault(encrypted, masterPassword);
      _pendingBiometricPrompt = _biometricAvailable && !_biometricEnabled;
      await _establishSession(
        doc: doc,
        masterPassword: masterPassword,
        salt: decrypted.salt,
        iterations: decrypted.iterations,
      );
      _hasLocalVault = true;
    } finally {
      _setBusy(false);
    }
  }

  Future<void> unlock(String masterPassword) async {
    _setBusy(true);
    try {
      final raw = await _storage.readEncryptedVault();
      if (raw == null) {
        throw const VaultDecryptionException('未找到本地保险库文件。');
      }
      final decrypted = await _crypto.decryptVault(raw, masterPassword);
      var doc = VaultDocument.fromJsonString(decrypted.plaintextJson);
      final deviceId = await _storage.getOrCreateDeviceId();
      if (doc.deviceId.isEmpty) {
        doc = doc.copyWith(deviceId: deviceId);
      }

      await _establishSession(
        doc: doc,
        masterPassword: masterPassword,
        salt: decrypted.salt,
        iterations: decrypted.iterations,
      );
      _hasLocalVault = true;
    } finally {
      _setBusy(false);
    }
  }

  Future<void> _establishSession({
    required VaultDocument doc,
    required String masterPassword,
    required List<int> salt,
    required int iterations,
  }) async {
    _document = doc;
    _masterPassword = masterPassword;
    _configSalt = salt;
    _configIterations = iterations;
    _privacyMaskEnabled = _prefs.defaultPrivacyMask;
    _suppressAutoBiometric = false;
    _isUnlocked = true;
    unawaited(_syncAutofillBridge());
    if (_prefs.expiryNotificationsEnabled) {
      unawaited(checkAndNotifyExpiring());
    }
  }

  Future<BiometricAuthResult> enableBiometricUnlock() async {
    final pwd = _masterPassword;
    if (!_isUnlocked || pwd == null || pwd.isEmpty) {
      return const BiometricAuthResult(
        ok: false,
        message: '请先解锁保险库后再开启生物识别',
      );
    }
    final res = await _securityService.enableBiometric(secret: pwd);
    if (res.ok) {
      _biometricEnabled = true;
      notifyListeners();
    }
    return res;
  }

  Future<void> disableBiometricUnlock() async {
    await _securityService.disableBiometric();
    if (_biometricEnabled) {
      _biometricEnabled = false;
      notifyListeners();
    }
  }

  Future<BiometricAuthResult> unlockWithBiometric() async {
    if (!_biometricEnabled) {
      return const BiometricAuthResult(
        ok: false,
        message: '尚未开启生物识别解锁',
      );
    }
    final res = await _securityService.authenticateBiometric();
    if (!res.ok) {
      if (res.invalidated) {
        _biometricEnabled = false;
        notifyListeners();
      }
      return res;
    }

    final secret = res.secret;
    if (secret == null || secret.isEmpty) {
      return const BiometricAuthResult(
        ok: false,
        message: '未能读取生物识别解密凭据，请使用主密码',
      );
    }

    try {
      await unlock(secret);
      return const BiometricAuthResult(ok: true);
    } on VaultDecryptionException catch (e) {
      await disableBiometricUnlock();
      return BiometricAuthResult(
        ok: false,
        invalidated: true,
        message: '${e.message} 已自动重置生物识别绑定',
      );
    }
  }

  void lock({bool manual = true}) {
    _isUnlocked = false;
    _suppressAutoBiometric = manual;
    _document = null;
    _masterPassword = null;
    _configSalt = null;
    _pausedAt = null;
    _attachmentCache.clear();
    unawaited(AutofillBridgeService.instance.clearUnlockedAccounts());
    notifyListeners();
  }

  Future<void> _persistDocument(VaultDocument nextDoc) async {
    final password = _masterPassword;
    if (password == null) return;

    final encrypted = await _crypto.encryptVault(
      nextDoc.toJsonString(),
      password,
      revision: nextDoc.revision,
      deviceId: nextDoc.deviceId,
      updatedAt: nextDoc.updatedAt,
    );
    await _storage.writeEncryptedVault(encrypted);
    _document = nextDoc;
    _hasLocalVault = true;
    unawaited(_syncAutofillBridge());
    notifyListeners();
  }

  Future<void> _syncAutofillBridge() async {
    if (!_isUnlocked || _document == null) {
      await AutofillBridgeService.instance.clearUnlockedAccounts();
      return;
    }
    final accounts = activeItems
        .where((e) => e.category == AssetCategory.account)
        .map((e) {
          final d = e.accountDetails;
          return <String, String>{
            'id': e.id,
            'title': e.title,
            'username': d.username,
            'email': d.email,
            'password': d.password,
            'website': d.website,
            'appName': d.appName,
          };
        })
        .toList(growable: false);
    await AutofillBridgeService.instance.syncUnlockedAccounts(accounts);
  }

  Future<bool> checkAndNotifyExpiring() async {
    if (!_isUnlocked) return false;
    final esims = expiringEsims;
    final cards = expiringBankCards;
    final keys = expiringDeveloperKeys;
    final total = esims.length + cards.length + keys.length;
    if (total <= 0) return false;
    final parts = <String>[
      if (esims.isNotEmpty) '${esims.length} 张 SIM 卡保号/到期',
      if (cards.isNotEmpty) '${cards.length} 张银行卡即将到期',
      if (keys.isNotEmpty) '${keys.length} 项开发密钥需要轮换',
    ];
    return ExpiryNotificationService.instance.showExpiryReminder(
      expiringCount: total,
      summary: '即将到期：${parts.join('、')}，请及时处理。',
    );
  }

  String newId() => _uuid.v4();

  VaultItem? itemById(String id) {
    final items = activeItems;
    for (final item in items) {
      if (item.id == id) return item;
    }
    return null;
  }

  List<ResolvedAssetLink> linksForItem(String itemId) {
    final doc = _document;
    if (doc == null) return const [];
    final itemsMap = <String, VaultItem>{
      for (final item in doc.activeItems) item.id: item,
    };

    final resolved = <ResolvedAssetLink>[];
    for (final link in doc.activeLinks) {
      if (link.sourceId == itemId) {
        final target = itemsMap[link.targetId];
        if (target != null) {
          resolved.add(ResolvedAssetLink(
            link: link,
            otherItem: target,
            isOutgoing: true,
          ));
        }
      } else if (link.targetId == itemId) {
        final source = itemsMap[link.sourceId];
        if (source != null) {
          resolved.add(ResolvedAssetLink(
            link: link,
            otherItem: source,
            isOutgoing: false,
          ));
        }
      }
    }
    return resolved;
  }

  int linkCountForItem(String itemId) {
    final doc = _document;
    if (doc == null) return 0;
    var count = 0;
    for (final link in doc.activeLinks) {
      if (link.sourceId == itemId || link.targetId == itemId) {
        count++;
      }
    }
    return count;
  }

  Future<void> upsertItem(VaultItem item) async {
    final doc = _document;
    if (doc == null) return;
    final now = DateTime.now().toUtc();
    final updatedItem = item.copyWith(
      id: item.id.isEmpty ? _uuid.v4() : item.id,
      updatedAt: now,
      clearDeletedAt: true,
    );

    final nextItems = List<VaultItem>.from(doc.items);
    final idx = nextItems.indexWhere((e) => e.id == updatedItem.id);
    if (idx >= 0) {
      nextItems[idx] = updatedItem;
    } else {
      nextItems.insert(0, updatedItem);
    }

    await _persistDocument(doc.copyWith(
      revision: doc.revision + 1,
      updatedAt: now,
      items: nextItems,
    ));
  }

  Future<void> toggleFavorite(String itemId) async {
    final existing = itemById(itemId);
    if (existing == null) return;
    await upsertItem(existing.copyWith(isFavorite: !existing.isFavorite));
  }

  Future<void> deleteItem(String itemId) async {
    final doc = _document;
    if (doc == null) return;
    final now = DateTime.now().toUtc();

    final nextItems = doc.items.map((item) {
      if (item.id == itemId) {
        return item.copyWith(deletedAt: now, updatedAt: now);
      }
      return item;
    }).toList();

    final nextLinks = doc.links.map((link) {
      if (!link.isDeleted &&
          (link.sourceId == itemId || link.targetId == itemId)) {
        return link.copyWith(deletedAt: now, updatedAt: now);
      }
      return link;
    }).toList();

    await _persistDocument(doc.copyWith(
      revision: doc.revision + 1,
      updatedAt: now,
      items: nextItems,
      links: nextLinks,
    ));
  }

  List<VaultItem> get deletedItems {
    final doc = _document;
    if (doc == null) return const [];
    final list = doc.items.where((e) => e.isDeleted).toList();
    list.sort((a, b) =>
        (b.deletedAt ?? b.updatedAt).compareTo(a.deletedAt ?? a.updatedAt));
    return list;
  }

  Future<void> restoreItem(String itemId) async {
    final doc = _document;
    if (doc == null) return;
    final now = DateTime.now().toUtc();
    final nextItems = doc.items.map((item) {
      if (item.id == itemId) {
        return item.copyWith(clearDeletedAt: true, updatedAt: now);
      }
      return item;
    }).toList();
    final activeIds =
        nextItems.where((e) => !e.isDeleted).map((e) => e.id).toSet();
    final nextLinks = doc.links.map((link) {
      if (link.isDeleted &&
          (link.sourceId == itemId || link.targetId == itemId) &&
          activeIds.contains(link.sourceId) &&
          activeIds.contains(link.targetId)) {
        return link.copyWith(clearDeletedAt: true, updatedAt: now);
      }
      return link;
    }).toList();

    await _persistDocument(doc.copyWith(
      revision: doc.revision + 1,
      updatedAt: now,
      items: nextItems,
      links: nextLinks,
    ));
  }

  Future<void> permanentlyDeleteItem(String itemId) async {
    final doc = _document;
    if (doc == null) return;
    final now = DateTime.now().toUtc();
    final target = doc.items.where((e) => e.id == itemId).toList();
    for (final item in target) {
      for (final att in item.attachments) {
        await deleteAttachmentFile(att.id);
      }
    }
    final nextItems = doc.items.where((e) => e.id != itemId).toList();
    final nextLinks = doc.links
        .where((l) => l.sourceId != itemId && l.targetId != itemId)
        .toList();
    await _persistDocument(doc.copyWith(
      revision: doc.revision + 1,
      updatedAt: now,
      items: nextItems,
      links: nextLinks,
    ));
  }

  Future<void> emptyTrash() async {
    final doc = _document;
    if (doc == null) return;
    final now = DateTime.now().toUtc();
    final trashed = doc.items.where((e) => e.isDeleted).toList();
    if (trashed.isEmpty) return;
    final trashedIds = trashed.map((e) => e.id).toSet();
    for (final item in trashed) {
      for (final att in item.attachments) {
        await deleteAttachmentFile(att.id);
      }
    }
    final nextItems = doc.items.where((e) => !e.isDeleted).toList();
    final nextLinks = doc.links
        .where(
          (l) =>
              !trashedIds.contains(l.sourceId) &&
              !trashedIds.contains(l.targetId),
        )
        .toList();
    await _persistDocument(doc.copyWith(
      revision: doc.revision + 1,
      updatedAt: now,
      items: nextItems,
      links: nextLinks,
    ));
  }

  Future<void> batchDeleteItems(Set<String> itemIds) async {
    final doc = _document;
    if (doc == null || itemIds.isEmpty) return;
    final now = DateTime.now().toUtc();
    final nextItems = doc.items.map((item) {
      if (itemIds.contains(item.id) && !item.isDeleted) {
        return item.copyWith(deletedAt: now, updatedAt: now);
      }
      return item;
    }).toList();
    final nextLinks = doc.links.map((link) {
      if (!link.isDeleted &&
          (itemIds.contains(link.sourceId) ||
              itemIds.contains(link.targetId))) {
        return link.copyWith(deletedAt: now, updatedAt: now);
      }
      return link;
    }).toList();
    await _persistDocument(doc.copyWith(
      revision: doc.revision + 1,
      updatedAt: now,
      items: nextItems,
      links: nextLinks,
    ));
  }

  Future<void> batchSetFavorite(Set<String> itemIds, bool favorite) async {
    final doc = _document;
    if (doc == null || itemIds.isEmpty) return;
    final now = DateTime.now().toUtc();
    final nextItems = doc.items.map((item) {
      if (itemIds.contains(item.id) && !item.isDeleted) {
        return item.copyWith(isFavorite: favorite, updatedAt: now);
      }
      return item;
    }).toList();
    await _persistDocument(doc.copyWith(
      revision: doc.revision + 1,
      updatedAt: now,
      items: nextItems,
    ));
  }

  Future<void> batchAddTag(Set<String> itemIds, String rawTag) async {
    final doc = _document;
    final tag = rawTag.trim();
    if (doc == null || itemIds.isEmpty || tag.isEmpty) return;
    final now = DateTime.now().toUtc();
    final nextItems = doc.items.map((item) {
      if (itemIds.contains(item.id) &&
          !item.isDeleted &&
          !item.tags.contains(tag)) {
        return item.copyWith(tags: [...item.tags, tag], updatedAt: now);
      }
      return item;
    }).toList();
    await _persistDocument(doc.copyWith(
      revision: doc.revision + 1,
      updatedAt: now,
      items: nextItems,
    ));
  }

  Future<String> exportSelectedItemsEncrypted(
    Set<String> itemIds, {
    String? exportPassword,
  }) async {
    final doc = _document;
    if (doc == null) throw StateError('Vault must be unlocked');
    final effectivePwd =
        (exportPassword == null || exportPassword.trim().isEmpty)
            ? (_masterPassword ?? '')
            : exportPassword.trim();
    if (effectivePwd.isEmpty) {
      throw StateError('Missing export password');
    }
    final selectedItems = doc.activeItems
        .where((item) => itemIds.contains(item.id))
        .toList();
    final selectedLinks = doc.activeLinks
        .where(
          (l) => itemIds.contains(l.sourceId) && itemIds.contains(l.targetId),
        )
        .toList();
    final subDoc = doc.copyWith(
      items: selectedItems,
      links: selectedLinks,
      updatedAt: DateTime.now().toUtc(),
    );
    return _crypto.encryptVault(
      subDoc.toJsonString(),
      effectivePwd,
      revision: subDoc.revision,
      deviceId: subDoc.deviceId,
      updatedAt: subDoc.updatedAt,
    );
  }

  Future<void> checkInEsimKeepAlive(String itemId) async {
    final item = itemById(itemId);
    if (item == null || item.category != AssetCategory.esim) return;
    final d = item.esimDetails;
    final rolled = EsimUtils.rollForwardKeepAlive(
      cycleDays: d.keepAliveCycleDays,
    );
    final nextDetails = Map<String, dynamic>.from(item.details)
      ..['lastKeepAliveDate'] = rolled.lastKeepAliveDate
      ..['expiryDate'] = rolled.nextExpiryDate;
    await upsertItem(item.copyWith(details: nextDetails));
  }

  Future<void> addLink({
    required String sourceId,
    required String targetId,
    required LinkRelationType relationType,
    String customLabel = '',
    String note = '',
  }) async {
    final doc = _document;
    if (doc == null || sourceId == targetId) return;

    final now = DateTime.now().toUtc();
    final duplicate = doc.activeLinks.any((l) =>
        l.sourceId == sourceId &&
        l.targetId == targetId &&
        l.relationType == relationType &&
        l.customLabel == customLabel.trim());
    if (duplicate) return;

    final link = AssetLink(
      id: _uuid.v4(),
      sourceId: sourceId,
      targetId: targetId,
      relationType: relationType,
      customLabel: customLabel.trim(),
      note: note.trim(),
      createdAt: now,
      updatedAt: now,
    );

    final nextLinks = <AssetLink>[link, ...doc.links];
    await _persistDocument(doc.copyWith(
      revision: doc.revision + 1,
      updatedAt: now,
      links: nextLinks,
    ));
  }

  Future<void> deleteLink(String linkId) async {
    final doc = _document;
    if (doc == null) return;
    final now = DateTime.now().toUtc();
    final nextLinks = doc.links.map((l) {
      if (l.id == linkId) {
        return l.copyWith(deletedAt: now, updatedAt: now);
      }
      return l;
    }).toList();

    await _persistDocument(doc.copyWith(
      revision: doc.revision + 1,
      updatedAt: now,
      links: nextLinks,
    ));
  }

  // --- Audit & Insights ---

  List<VaultItem> get expiringEsims {
    final list = activeItems
        .where((e) => e.category == AssetCategory.esim)
        .where((e) {
          final status = EsimUtils.evaluateKeepAliveStatus(
            e.esimDetails.expiryDate,
          );
          return status == KeepAliveStatus.expired ||
              status == KeepAliveStatus.urgent ||
              status == KeepAliveStatus.upcoming;
        })
        .toList();
    list.sort((a, b) {
      final da = EsimUtils.daysRemaining(a.esimDetails.expiryDate) ?? 9999;
      final db = EsimUtils.daysRemaining(b.esimDetails.expiryDate) ?? 9999;
      return da.compareTo(db);
    });
    return list;
  }

  List<VaultItem> get expiringBankCards {
    final list = activeItems
        .where((e) => e.category == AssetCategory.bankCard)
        .where((e) {
          final days = CardUtils.daysUntilExpiry(e.bankCardDetails.expiryDate);
          return days != null && days <= 60;
        })
        .toList();
    list.sort((a, b) {
      final da = CardUtils.daysUntilExpiry(a.bankCardDetails.expiryDate) ?? 9999;
      final db = CardUtils.daysUntilExpiry(b.bankCardDetails.expiryDate) ?? 9999;
      return da.compareTo(db);
    });
    return list;
  }

  List<VaultItem> get expiringDeveloperKeys {
    final list = activeItems
        .where((e) => e.category == AssetCategory.developerKey)
        .where((e) {
          final days =
              EsimUtils.daysRemaining(e.developerKeyDetails.expiresAt);
          return days != null && days <= 30;
        })
        .toList();
    list.sort((a, b) {
      final da = EsimUtils.daysRemaining(a.developerKeyDetails.expiresAt) ??
          9999;
      final db = EsimUtils.daysRemaining(b.developerKeyDetails.expiresAt) ??
          9999;
      return da.compareTo(db);
    });
    return list;
  }

  PasswordAnalysis analyzeItemPassword(VaultItem item) {
    final pwd = item.primaryPassword ?? '';
    return PasswordGenerator.analyzeStrength(
      pwd,
      contextTokens: item.passwordContextTokens,
    );
  }

  List<PasswordAuditEntry> get weakPasswordAudits {
    final audits = <PasswordAuditEntry>[];
    for (final item in activeItems) {
      final pwd = item.primaryPassword;
      if (pwd == null || pwd.isEmpty) continue;
      final analysis = analyzeItemPassword(item);
      if (analysis.strength == PasswordStrength.weak ||
          analysis.strength == PasswordStrength.fair) {
        audits.add(PasswordAuditEntry(item: item, analysis: analysis));
      }
    }
    audits.sort((a, b) {
      final idxCmp = a.analysis.strength.index
          .compareTo(b.analysis.strength.index);
      return idxCmp != 0
          ? idxCmp
          : a.analysis.entropyBits.compareTo(b.analysis.entropyBits);
    });
    return audits;
  }

  List<VaultItem> get weakPasswordItems =>
      weakPasswordAudits.map((e) => e.item).toList();

  Map<String, List<VaultItem>> get reusedPasswordGroups {
    final groups = <String, List<VaultItem>>{};
    for (final item in activeItems) {
      final pwd = item.primaryPassword;
      if (pwd == null || pwd.isEmpty) continue;
      groups.putIfAbsent(pwd, () => <VaultItem>[]).add(item);
    }
    groups.removeWhere((_, items) => items.length < 2);
    return groups;
  }

  List<VaultItem> get totpItems {
    return activeItems.where((e) => e.totpSecret != null).toList();
  }

  int get securityScore {
    if (activeItems.isEmpty) return 100;
    var score = 100;
    score -= weakPasswordAudits.length * 10;
    score -= reusedPasswordGroups.length * 12;
    for (final esim in expiringEsims) {
      final status = EsimUtils.evaluateKeepAliveStatus(
        esim.esimDetails.expiryDate,
      );
      if (status == KeepAliveStatus.expired) {
        score -= 15;
      } else if (status == KeepAliveStatus.urgent) {
        score -= 8;
      } else {
        score -= 3;
      }
    }
    score -= expiringBankCards.length * 5;
    for (final key in expiringDeveloperKeys) {
      final days =
          EsimUtils.daysRemaining(key.developerKeyDetails.expiresAt) ?? 99;
      if (days < 0) {
        score -= 10;
      } else if (days <= 14) {
        score -= 5;
      } else {
        score -= 2;
      }
    }
    return score.clamp(0, 100);
  }

  // --- Offline Encrypted Backup (.prism) ---

  Future<String> exportEncryptedPayload() async {
    final doc = _document;
    final password = _masterPassword;
    if (doc == null || password == null) {
      throw const VaultDecryptionException('保险库未解锁。');
    }
    return _crypto.encryptVault(
      doc.toJsonString(),
      password,
      revision: doc.revision,
      deviceId: doc.deviceId,
      updatedAt: doc.updatedAt,
    );
  }

  Future<String> importEncryptedPayload(
    String payload,
    String importPassword, {
    required bool mergeWithCurrent,
  }) async {
    final decrypted = await _crypto.decryptVault(payload, importPassword);
    final importedDoc = VaultDocument.fromJsonString(decrypted.plaintextJson);

    if (!_isUnlocked || _document == null) {
      final deviceId = await _storage.getOrCreateDeviceId();
      final nextDoc = importedDoc.copyWith(deviceId: deviceId);
      final encrypted = await _crypto.encryptVault(
        nextDoc.toJsonString(),
        importPassword,
        revision: nextDoc.revision,
        deviceId: deviceId,
        updatedAt: nextDoc.updatedAt,
      );
      await _storage.writeEncryptedVault(encrypted);
      await _establishSession(
        doc: nextDoc,
        masterPassword: importPassword,
        salt: decrypted.salt,
        iterations: decrypted.iterations,
      );
      _hasLocalVault = true;
      return '已导入 ${nextDoc.activeItems.length} 项资产与 ${nextDoc.activeLinks.length} 条关联';
    }

    final current = _document!;
    final existing = await _storage.readEncryptedVault();
    if (existing != null) {
      await _storage.createLocalSnapshot(existing);
    }

    if (mergeWithCurrent) {
      final result = VaultMerger.merge(current, importedDoc);
      await _persistDocument(result.mergedDocument);
      return result.summary;
    } else {
      final nextDoc = importedDoc.copyWith(
        deviceId: current.deviceId,
        revision: current.revision + 1,
        updatedAt: DateTime.now().toUtc(),
      );
      await _persistDocument(nextDoc);
      return '已覆盖恢复 ${nextDoc.activeItems.length} 项资产';
    }
  }

  Future<AssetAttachment> saveAttachment(
    Uint8List bytes, {
    required String fileName,
    String mimeType = 'image/jpeg',
  }) async {
    final password = _masterPassword;
    if (password == null) {
      throw StateError('Vault must be unlocked');
    }
    final id = newId();
    final encrypted = await _crypto.encryptAttachmentBytes(bytes, password);
    await _storage.writeEncryptedAttachment(id, encrypted);
    if (_attachmentCache.length > 40) {
      _attachmentCache.clear();
    }
    _attachmentCache[id] = bytes;
    return AssetAttachment(
      id: id,
      fileName: fileName,
      mimeType: mimeType,
      sizeBytes: bytes.length,
      createdAt: DateTime.now().toUtc(),
    );
  }

  Future<Uint8List?> loadAttachmentBytes(String attachmentId) async {
    final cached = _attachmentCache[attachmentId];
    if (cached != null) return cached;
    final password = _masterPassword;
    if (password == null) return null;
    final payload = await _storage.readEncryptedAttachment(attachmentId);
    if (payload == null) return null;
    final plain = await _crypto.decryptAttachmentBytes(payload, password);
    if (_attachmentCache.length > 40) {
      _attachmentCache.clear();
    }
    _attachmentCache[attachmentId] = plain;
    return plain;
  }

  Future<void> deleteAttachmentFile(String attachmentId) async {
    _attachmentCache.remove(attachmentId);
    await _storage.deleteEncryptedAttachment(attachmentId);
  }

  Future<int> get storedAttachmentCount async {
    final ids = await _storage.listAttachmentIds();
    return ids.length;
  }

  Future<Uint8List> exportBackupZip({
    bool includeVault = true,
    bool includeAttachments = true,
  }) async {
    final archive = Archive();
    var exportedAttachments = 0;

    if (includeVault) {
      final vaultPayload = await exportEncryptedPayload();
      final vaultBytes = utf8.encode(vaultPayload);
      archive.addFile(ArchiveFile('vault.prism', vaultBytes.length, vaultBytes));
    }

    if (includeAttachments) {
      final referencedIds = <String>{
        for (final item in activeItems)
          for (final att in item.attachments) att.id,
      };
      final allIds = await _storage.listAttachmentIds();
      final targetIds = referencedIds.isNotEmpty
          ? referencedIds.where((id) => allIds.contains(id)).toList()
          : allIds;
      for (final id in targetIds) {
        final payload = await _storage.readEncryptedAttachment(id);
        if (payload == null) continue;
        final bytes = utf8.encode(payload);
        archive.addFile(
          ArchiveFile('attachments/$id.prismimg', bytes.length, bytes),
        );
        exportedAttachments++;
      }
    }

    final manifest = utf8.encode(
      jsonEncode(<String, dynamic>{
        'format': 'prism-backup-zip-v1',
        'includesVault': includeVault,
        'includesAttachments': includeAttachments,
        'itemCount': includeVault ? activeItems.length : 0,
        'attachmentCount': exportedAttachments,
        'exportedAt': DateTime.now().toUtc().toIso8601String(),
      }),
    );
    archive.addFile(ArchiveFile('manifest.json', manifest.length, manifest));

    final encoded = ZipEncoder().encode(archive);
    return Uint8List.fromList(encoded);
  }

  Future<String> importBackupZip(
    Uint8List zipBytes,
    String importPassword, {
    bool mergeWithCurrent = true,
    bool importVault = true,
    bool importAttachments = true,
  }) async {
    final Archive archive;
    try {
      archive = ZipDecoder().decodeBytes(zipBytes);
    } catch (_) {
      throw const VaultDecryptionException('ZIP 压缩包格式无效或已损坏。');
    }

    ArchiveFile? vaultFile;
    final attachmentFiles = <ArchiveFile>[];
    for (final file in archive.files) {
      if (!file.isFile) continue;
      if (file.name == 'vault.prism') {
        vaultFile = file;
      } else if (file.name.startsWith('attachments/') &&
          file.name.endsWith('.prismimg')) {
        attachmentFiles.add(file);
      }
    }

    final parts = <String>[];
    if (importVault && vaultFile != null) {
      final raw = utf8.decode(vaultFile.content as List<int>);
      final msg = await importEncryptedPayload(
        raw,
        importPassword,
        mergeWithCurrent: mergeWithCurrent,
      );
      parts.add(msg);
    }

    if (importAttachments && attachmentFiles.isNotEmpty) {
      final targetPassword = _masterPassword ?? importPassword;
      var count = 0;
      for (final file in attachmentFiles) {
        final name = file.name.split('/').last;
        final id = name.substring(0, name.length - '.prismimg'.length);
        final payload = utf8.decode(file.content as List<int>);
        final plain =
            await _crypto.decryptAttachmentBytes(payload, importPassword);
        final reEncrypted = targetPassword == importPassword
            ? payload
            : await _crypto.encryptAttachmentBytes(plain, targetPassword);
        await _storage.writeEncryptedAttachment(id, reEncrypted);
        _attachmentCache[id] = plain;
        count++;
      }
      parts.add('导入 $count 张加密图片');
    }

    if (parts.isEmpty) {
      throw const VaultDecryptionException('ZIP 包中未找到可导入的资产或加密图片数据。');
    }
    notifyListeners();
    return parts.join('；');
  }

  Future<void> changeMasterPassword(
    String currentPassword,
    String newPassword,
  ) async {
    if (_masterPassword != currentPassword) {
      throw const VaultDecryptionException('当前主密码不正确。');
    }
    final doc = _document;
    if (doc == null) return;

    _setBusy(true);
    try {
      final nextDoc = doc.copyWith(
        revision: doc.revision + 1,
        updatedAt: DateTime.now().toUtc(),
      );
      final encrypted = await _crypto.encryptVault(
        nextDoc.toJsonString(),
        newPassword,
        revision: nextDoc.revision,
        deviceId: nextDoc.deviceId,
        updatedAt: nextDoc.updatedAt,
      );
      await _storage.writeEncryptedVault(encrypted);
      final decrypted = await _crypto.decryptVault(encrypted, newPassword);

      final attachmentIds = await _storage.listAttachmentIds();
      for (final id in attachmentIds) {
        final payload = await _storage.readEncryptedAttachment(id);
        if (payload == null) continue;
        final plain =
            await _crypto.decryptAttachmentBytes(payload, currentPassword);
        final reEncrypted =
            await _crypto.encryptAttachmentBytes(plain, newPassword);
        await _storage.writeEncryptedAttachment(id, reEncrypted);
      }

      _masterPassword = newPassword;
      _configSalt = decrypted.salt;
      _configIterations = decrypted.iterations;
      _document = nextDoc;

      if (_biometricEnabled) {
        await disableBiometricUnlock();
      }
      notifyListeners();
    } finally {
      _setBusy(false);
    }
  }

  bool get hasSampleData {
    final doc = _document;
    if (doc == null) return false;
    return doc.activeItems
        .any((item) => SampleVaultData.sampleItemIds.contains(item.id));
  }

  Future<void> loadSampleData() async {
    final doc = _document;
    if (doc == null) return;
    final cleanedDoc = doc.copyWith(
      items: doc.items
          .where((item) => !SampleVaultData.sampleItemIds.contains(item.id))
          .toList(),
      links: doc.links
          .where((link) => !SampleVaultData.sampleLinkIds.contains(link.id))
          .toList(),
    );
    final sample = SampleVaultData.build(deviceId: doc.deviceId);
    final merged = VaultMerger.merge(cleanedDoc, sample);
    await _persistDocument(merged.mergedDocument);
  }

  Future<void> clearSampleData() async {
    final doc = _document;
    if (doc == null) return;
    final now = DateTime.now().toUtc();
    final updated = doc.copyWith(
      revision: doc.revision + 1,
      updatedAt: now,
      items: doc.items
          .where((item) => !SampleVaultData.sampleItemIds.contains(item.id))
          .toList(),
      links: doc.links
          .where(
            (link) =>
                !SampleVaultData.sampleLinkIds.contains(link.id) &&
                !SampleVaultData.sampleItemIds.contains(link.sourceId) &&
                !SampleVaultData.sampleItemIds.contains(link.targetId),
          )
          .toList(),
    );
    await _persistDocument(updated);
  }

  Future<void> wipeLocalVault() async {
    await disableBiometricUnlock();
    await _storage.deleteVault();
    _hasLocalVault = false;
    lock();
  }

  List<int>? get configSalt => _configSalt;
  int get configIterations => _configIterations;

  void _setBusy(bool value) {
    _isBusy = value;
    notifyListeners();
  }
}

import 'dart:async';
import 'dart:convert';

import 'package:cryptography/cryptography.dart';
import 'package:material_ui/material_ui.dart';
import 'package:prism_ui/prism_ui.dart' as pui show LiquidGlassQuality;
import 'package:uuid/uuid.dart';

import '../crypto/password_generator.dart';
import '../crypto/vault_crypto.dart';
import '../models/asset_category.dart';
import '../models/asset_link.dart';
import '../models/vault_document.dart';
import '../models/vault_item.dart';
import '../models/webdav_config.dart';
import '../services/device_security_service.dart';
import '../storage/vault_storage.dart';
import '../sync/sync_service.dart';
import '../sync/vault_merger.dart';
import '../sync/webdav_client.dart';
import '../utils/card_utils.dart';
import '../utils/esim_utils.dart';
import '../utils/sample_data.dart';

enum SyncPhase { idle, syncing, success, error }

class VaultController extends ChangeNotifier {
  final VaultStorage _storage;
  final VaultCrypto _crypto;
  final SyncService _syncService;
  final DeviceSecurityService _securityService;
  final Uuid _uuid = const Uuid();

  VaultController({
    VaultStorage? storage,
    VaultCrypto? crypto,
    SyncService? syncService,
    DeviceSecurityService? securityService,
  })  : _storage = storage ?? createVaultStorage(),
        _crypto = crypto ?? const VaultCrypto(),
        _syncService = syncService ??
            SyncService(
              crypto: crypto ?? const VaultCrypto(),
            ),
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
  SecretKey? _configKey;
  List<int>? _configSalt;
  int _configIterations = VaultCrypto.defaultIterations;

  WebDavConfig _webDavConfig = const WebDavConfig();
  SyncPhase _syncPhase = SyncPhase.idle;
  String _syncStatusMessage = '';
  DateTime? _pausedAt;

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
  WebDavConfig get webDavConfig => _webDavConfig;
  SyncPhase get syncPhase => _syncPhase;
  String get syncStatusMessage => _syncStatusMessage;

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
    _configKey = await VaultCrypto.deriveKey(
      masterPassword: masterPassword,
      salt: salt,
      iterations: iterations,
      useIsolate: _crypto.useIsolate,
    );
    _privacyMaskEnabled = _prefs.defaultPrivacyMask;
    _suppressAutoBiometric = false;
    _isUnlocked = true;

    await _loadEncryptedWebDavConfig();
  }

  Future<void> _loadEncryptedWebDavConfig() async {
    final key = _configKey;
    if (key == null) return;
    final encrypted = await _storage.readEncryptedWebDavConfig();
    if (encrypted == null || encrypted.isEmpty) {
      _webDavConfig = const WebDavConfig();
      return;
    }
    try {
      final plain = await VaultCrypto.decryptConfigString(encrypted, key);
      _webDavConfig = WebDavConfig.fromJson(
        jsonDecode(plain) as Map<String, dynamic>,
      );
    } catch (_) {
      _webDavConfig = const WebDavConfig();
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
    _configKey = null;
    _configSalt = null;
    _webDavConfig = const WebDavConfig();
    _syncPhase = SyncPhase.idle;
    _pausedAt = null;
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
    notifyListeners();

    if (_webDavConfig.isSyncEnabled && _webDavConfig.autoSyncOnSave) {
      unawaited(syncWithWebDav(silent: true));
    }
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

  List<VaultItem> get weakPasswordItems {
    return activeItems.where((item) {
      final pwd = item.primaryPassword;
      if (pwd == null || pwd.isEmpty) return false;
      final analysis = PasswordGenerator.analyzeStrength(pwd);
      return analysis.strength == PasswordStrength.weak ||
          analysis.strength == PasswordStrength.fair;
    }).toList();
  }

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
    score -= weakPasswordItems.length * 10;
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
    return score.clamp(0, 100);
  }

  // --- WebDAV Sync & Backup ---

  Future<void> saveWebDavConfig(WebDavConfig config) async {
    _webDavConfig = config;
    final key = _configKey;
    if (key != null) {
      final encrypted = await VaultCrypto.encryptConfigString(
        jsonEncode(config.toJson()),
        key,
      );
      await _storage.writeEncryptedWebDavConfig(encrypted);
    }
    notifyListeners();
  }

  Future<WebDavTestResult> testWebDav(WebDavConfig config) {
    return _syncService.webDavClient.testConnection(config);
  }

  Future<String> syncWithWebDav({bool silent = false}) async {
    final doc = _document;
    final password = _masterPassword;
    if (doc == null || password == null) {
      throw const WebDavException('保险库未解锁。');
    }
    if (!_webDavConfig.isConfigured) {
      throw const WebDavException('请先配置 WebDAV 服务器信息。');
    }

    _syncPhase = SyncPhase.syncing;
    if (!silent) {
      _syncStatusMessage = '正在连接 WebDAV 并合并数据...';
      notifyListeners();
    }

    try {
      final existing = await _storage.readEncryptedVault();
      if (existing != null) {
        await _storage.createLocalSnapshot(existing);
      }

      final res = await _syncService.syncNow(
        localDoc: doc,
        masterPassword: password,
        config: _webDavConfig,
      );

      await _storage.writeEncryptedVault(res.encryptedPayload);
      _document = res.document;
      _syncPhase = SyncPhase.success;
      _syncStatusMessage = res.summary;

      await saveWebDavConfig(
        _webDavConfig.copyWith(
          lastSyncAt: res.syncedAt,
          lastSyncMessage: res.summary,
        ),
      );
      return res.summary;
    } catch (e) {
      _syncPhase = SyncPhase.error;
      _syncStatusMessage = e.toString();
      notifyListeners();
      rethrow;
    }
  }

  Future<void> restoreFromWebDav({
    required String masterPassword,
    required WebDavConfig config,
  }) async {
    _setBusy(true);
    try {
      final deviceId = await _storage.getOrCreateDeviceId();
      final restored = await _syncService.restoreFromWebDav(
        masterPassword: masterPassword,
        config: config,
        currentDeviceId: deviceId,
      );

      final existing = await _storage.readEncryptedVault();
      if (existing != null) {
        await _storage.createLocalSnapshot(existing);
      }

      final decrypted = await _crypto.decryptVault(
        restored.encryptedPayload,
        masterPassword,
      );
      await _storage.writeEncryptedVault(restored.encryptedPayload);
      await _establishSession(
        doc: restored.document,
        masterPassword: masterPassword,
        salt: decrypted.salt,
        iterations: decrypted.iterations,
      );
      _hasLocalVault = true;
      await saveWebDavConfig(
        config.copyWith(
          enabled: true,
          lastSyncAt: DateTime.now().toUtc(),
          lastSyncMessage: '已从 WebDAV 恢复保险库',
        ),
      );
    } finally {
      _setBusy(false);
    }
  }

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

      _masterPassword = newPassword;
      _configSalt = decrypted.salt;
      _configIterations = decrypted.iterations;
      _configKey = await VaultCrypto.deriveKey(
        masterPassword: newPassword,
        salt: decrypted.salt,
        iterations: decrypted.iterations,
        useIsolate: _crypto.useIsolate,
      );
      _document = nextDoc;

      if (_webDavConfig.isConfigured) {
        await saveWebDavConfig(_webDavConfig);
      }
      if (_biometricEnabled) {
        await disableBiometricUnlock();
      }
      notifyListeners();
    } finally {
      _setBusy(false);
    }
  }

  Future<void> loadSampleData() async {
    final doc = _document;
    if (doc == null) return;
    final sample = SampleVaultData.build(deviceId: doc.deviceId);
    final merged = VaultMerger.merge(doc, sample);
    await _persistDocument(merged.mergedDocument);
  }

  Future<void> wipeLocalVault() async {
    await disableBiometricUnlock();
    await _storage.deleteVault();
    await _storage.writeEncryptedWebDavConfig(null);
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

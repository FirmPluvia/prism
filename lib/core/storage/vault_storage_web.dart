import 'package:shared_preferences/shared_preferences.dart';
import 'package:uuid/uuid.dart';

import 'vault_storage.dart';

class WebVaultStorage implements VaultStorage {
  static const String _vaultKey = 'prism_vault_payload_v1';
  static const String _snapshotKey = 'prism_vault_snapshot_v1';
  static const String _prefsKey = 'prism_app_prefs_v1';
  static const String _deviceIdKey = 'prism_device_id_v1';

  @override
  Future<bool> hasVault() async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(_vaultKey);
    return raw != null && raw.trim().isNotEmpty;
  }

  @override
  Future<String?> readEncryptedVault() async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(_vaultKey);
    return (raw == null || raw.trim().isEmpty) ? null : raw;
  }

  @override
  Future<void> writeEncryptedVault(String payload) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_vaultKey, payload);
  }

  @override
  Future<void> createLocalSnapshot(String payload) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_snapshotKey, payload);
  }

  static const String _attPrefix = 'prism_att_v1_';

  @override
  Future<String?> readEncryptedAttachment(String attachmentId) async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString('$_attPrefix$attachmentId');
    return (raw == null || raw.trim().isEmpty) ? null : raw;
  }

  @override
  Future<void> writeEncryptedAttachment(
    String attachmentId,
    String payload,
  ) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString('$_attPrefix$attachmentId', payload);
  }

  @override
  Future<void> deleteEncryptedAttachment(String attachmentId) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove('$_attPrefix$attachmentId');
  }

  @override
  Future<List<String>> listAttachmentIds() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs
        .getKeys()
        .where((k) => k.startsWith(_attPrefix))
        .map((k) => k.substring(_attPrefix.length))
        .toList();
  }

  @override
  Future<void> deleteVault() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(_vaultKey);
    await prefs.remove(_snapshotKey);
    for (final key
        in prefs.getKeys().where((k) => k.startsWith(_attPrefix)).toList()) {
      await prefs.remove(key);
    }
  }

  @override
  Future<AppPreferences> readAppPrefs() async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(_prefsKey);
    if (raw == null || raw.isEmpty) return const AppPreferences();
    return AppPreferences.fromJsonString(raw);
  }

  @override
  Future<void> writeAppPrefs(AppPreferences appPrefs) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_prefsKey, appPrefs.toJsonString());
  }

  @override
  Future<String> getOrCreateDeviceId() async {
    final prefs = await SharedPreferences.getInstance();
    final existing = prefs.getString(_deviceIdKey);
    if (existing != null && existing.isNotEmpty) return existing;
    final created = const Uuid().v4();
    await prefs.setString(_deviceIdKey, created);
    return created;
  }
}

VaultStorage createPlatformVaultStorage() => WebVaultStorage();

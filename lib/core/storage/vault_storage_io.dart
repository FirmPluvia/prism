import 'dart:io';

import 'package:path_provider/path_provider.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:uuid/uuid.dart';

import 'vault_storage.dart';

class IoVaultStorage implements VaultStorage {
  static const String _prefsKey = 'prism_app_prefs_v1';
  static const String _webDavKey = 'prism_webdav_encrypted_v1';
  static const String _deviceIdKey = 'prism_device_id_v1';

  Future<Directory> _vaultDir() async {
    final base = await getApplicationDocumentsDirectory();
    final dir = Directory('${base.path}${Platform.pathSeparator}prism_vault');
    if (!await dir.exists()) {
      await dir.create(recursive: true);
    }
    return dir;
  }

  Future<File> _vaultFile() async {
    final dir = await _vaultDir();
    return File('${dir.path}${Platform.pathSeparator}vault.prism');
  }

  @override
  Future<bool> hasVault() async {
    final file = await _vaultFile();
    return file.exists();
  }

  @override
  Future<String?> readEncryptedVault() async {
    final file = await _vaultFile();
    if (!await file.exists()) return null;
    final content = await file.readAsString();
    return content.trim().isEmpty ? null : content;
  }

  @override
  Future<void> writeEncryptedVault(String payload) async {
    final dir = await _vaultDir();
    final target = File('${dir.path}${Platform.pathSeparator}vault.prism');
    final temp = File('${dir.path}${Platform.pathSeparator}vault.prism.tmp');
    await temp.writeAsString(payload, flush: true);
    if (await target.exists()) {
      await target.delete();
    }
    await temp.rename(target.path);
  }

  @override
  Future<void> createLocalSnapshot(String payload) async {
    final dir = await _vaultDir();
    final snapDir = Directory('${dir.path}${Platform.pathSeparator}snapshots');
    if (!await snapDir.exists()) {
      await snapDir.create(recursive: true);
    }
    final ts = DateTime.now().toUtc().millisecondsSinceEpoch;
    final snap = File('${snapDir.path}${Platform.pathSeparator}vault_$ts.prism');
    await snap.writeAsString(payload, flush: true);

    // Retain only the 5 most recent snapshots.
    final entries = await snapDir
        .list()
        .where((e) => e is File && e.path.endsWith('.prism'))
        .cast<File>()
        .toList();
    entries.sort((a, b) => b.path.compareTo(a.path));
    for (final old in entries.skip(5)) {
      await old.delete();
    }
  }

  @override
  Future<void> deleteVault() async {
    final file = await _vaultFile();
    if (await file.exists()) {
      await file.delete();
    }
  }

  @override
  Future<String?> readEncryptedWebDavConfig() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getString(_webDavKey);
  }

  @override
  Future<void> writeEncryptedWebDavConfig(String? encryptedPayload) async {
    final prefs = await SharedPreferences.getInstance();
    if (encryptedPayload == null) {
      await prefs.remove(_webDavKey);
    } else {
      await prefs.setString(_webDavKey, encryptedPayload);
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

VaultStorage createPlatformVaultStorage() => IoVaultStorage();

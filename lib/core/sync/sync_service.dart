import '../crypto/vault_crypto.dart';
import '../models/vault_document.dart';
import '../models/webdav_config.dart';
import 'vault_merger.dart';
import 'webdav_client.dart';

class SyncExecutionResult {
  final VaultDocument document;
  final String encryptedPayload;
  final String summary;
  final DateTime syncedAt;

  const SyncExecutionResult({
    required this.document,
    required this.encryptedPayload,
    required this.summary,
    required this.syncedAt,
  });
}

class SyncService {
  final WebDavClient webDavClient;
  final VaultCrypto crypto;

  SyncService({
    WebDavClient? webDavClient,
    VaultCrypto? crypto,
  })  : webDavClient = webDavClient ?? WebDavClient(),
        crypto = crypto ?? const VaultCrypto();

  Future<SyncExecutionResult> syncNow({
    required VaultDocument localDoc,
    required String masterPassword,
    required WebDavConfig config,
  }) async {
    if (!config.isConfigured) {
      throw const WebDavException('WebDAV 尚未配置完成。');
    }

    await webDavClient.ensureDirectory(config);
    final remoteEncrypted = await webDavClient.downloadVault(config);

    VaultDocument nextDoc;
    String summary;

    if (remoteEncrypted == null || remoteEncrypted.trim().isEmpty) {
      nextDoc = localDoc.copyWith(
        revision: localDoc.revision + 1,
        updatedAt: DateTime.now().toUtc(),
      );
      summary = '首次上传加密保险库成功';
    } else {
      final DecryptedVaultPayload decrypted;
      try {
        decrypted = await crypto.decryptVault(remoteEncrypted, masterPassword);
      } on VaultDecryptionException {
        throw const WebDavException(
          '远端保险库主密码与当前不一致，或远端文件已损坏，已中止覆盖以保护数据。',
        );
      }

      final remoteDoc = VaultDocument.fromJsonString(decrypted.plaintextJson);
      final mergeResult = VaultMerger.merge(localDoc, remoteDoc);
      nextDoc = mergeResult.mergedDocument;
      summary = mergeResult.summary;
    }

    final payload = await crypto.encryptVault(
      nextDoc.toJsonString(),
      masterPassword,
      revision: nextDoc.revision,
      deviceId: nextDoc.deviceId,
      updatedAt: nextDoc.updatedAt,
    );
    await webDavClient.uploadVault(config, payload);

    return SyncExecutionResult(
      document: nextDoc,
      encryptedPayload: payload,
      summary: summary,
      syncedAt: DateTime.now().toUtc(),
    );
  }

  Future<({VaultDocument document, String encryptedPayload})> restoreFromWebDav({
    required String masterPassword,
    required WebDavConfig config,
    required String currentDeviceId,
  }) async {
    if (!config.isConfigured) {
      throw const WebDavException('请先填写完整的 WebDAV 连接信息。');
    }

    final remoteEncrypted = await webDavClient.downloadVault(config);
    if (remoteEncrypted == null || remoteEncrypted.trim().isEmpty) {
      throw const WebDavException('远端目录中未找到 vault.prism 保险库文件。');
    }

    final decrypted = await crypto.decryptVault(remoteEncrypted, masterPassword);
    final remoteDoc = VaultDocument.fromJsonString(decrypted.plaintextJson)
        .copyWith(deviceId: currentDeviceId);

    return (
      document: remoteDoc,
      encryptedPayload: remoteEncrypted,
    );
  }
}

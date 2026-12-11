import 'dart:async';
import 'dart:convert';

import 'package:http/http.dart' as http;

import '../models/webdav_config.dart';

class WebDavException implements Exception {
  final String message;
  final int? statusCode;

  const WebDavException(this.message, {this.statusCode});

  @override
  String toString() => message;
}

class WebDavTestResult {
  final bool ok;
  final int? statusCode;
  final String message;

  const WebDavTestResult({
    required this.ok,
    this.statusCode,
    required this.message,
  });
}

class WebDavClient {
  final http.Client _client;
  final Duration timeout;

  WebDavClient({
    http.Client? client,
    this.timeout = const Duration(seconds: 20),
  }) : _client = client ?? http.Client();

  Map<String, String> _authHeaders(WebDavConfig config) {
    final raw = '${config.username.trim()}:${config.password}';
    final encoded = base64Encode(utf8.encode(raw));
    return <String, String>{
      'Authorization': 'Basic $encoded',
    };
  }

  Uri _requireBaseUri(WebDavConfig config) {
    final uri = Uri.tryParse(config.normalizedBaseUrl);
    if (uri == null || !uri.hasScheme || uri.host.isEmpty) {
      throw const WebDavException('WebDAV 服务器地址格式无效，请检查是否以 https:// 开头。');
    }
    return uri;
  }

  Uri _requireFileUri(WebDavConfig config) {
    final uri = config.remoteFileUri;
    if (uri == null || !uri.hasScheme || uri.host.isEmpty) {
      throw const WebDavException('WebDAV 远端文件路径无效。');
    }
    return uri;
  }

  Future<http.StreamedResponse> _send(http.BaseRequest request) async {
    try {
      return await _client.send(request).timeout(timeout);
    } on TimeoutException {
      throw const WebDavException('WebDAV 连接超时，请检查网络或服务器地址。');
    } catch (e) {
      throw WebDavException('网络请求失败：$e');
    }
  }

  Future<WebDavTestResult> testConnection(WebDavConfig config) async {
    if (!config.isConfigured) {
      return const WebDavTestResult(
        ok: false,
        message: '请填写完整的服务器地址、用户名与密码。',
      );
    }

    final Uri baseUri;
    try {
      baseUri = _requireBaseUri(config);
    } on WebDavException catch (e) {
      return WebDavTestResult(ok: false, message: e.message);
    }

    try {
      final req = http.Request('PROPFIND', baseUri)
        ..headers.addAll(_authHeaders(config))
        ..headers['Depth'] = '0'
        ..headers['Content-Type'] = 'application/xml; charset=utf-8';

      final streamed = await _send(req);
      final code = streamed.statusCode;
      await streamed.stream.drain<void>();

      if (code == 200 || code == 207) {
        return WebDavTestResult(
          ok: true,
          statusCode: code,
          message: 'WebDAV 连接成功（HTTP $code），可正常读写同步目录。',
        );
      }
      if (code == 401 || code == 403) {
        return WebDavTestResult(
          ok: false,
          statusCode: code,
          message: config.preset == WebDavPreset.jianguoyun
              ? '认证失败（HTTP $code）：坚果云请使用「第三方应用密码」而非网页登录密码。'
              : '认证或权限失败（HTTP $code），请检查账号密码与目录权限。',
        );
      }
      if (code == 404) {
        return WebDavTestResult(
          ok: false,
          statusCode: code,
          message: '服务器路径不存在（HTTP 404），请检查 WebDAV 根地址是否正确。',
        );
      }
      return WebDavTestResult(
        ok: false,
        statusCode: code,
        message: '服务器返回异常状态码：HTTP $code',
      );
    } on WebDavException catch (e) {
      return WebDavTestResult(ok: false, message: e.message);
    }
  }

  Future<void> ensureDirectory(WebDavConfig config) async {
    final baseUri = _requireBaseUri(config);
    final dir = config.normalizedDirectory;
    if (dir.isEmpty) return;

    final segments = dir.split('/').where((s) => s.isNotEmpty).toList();
    var currentPath = baseUri.toString();

    for (final segment in segments) {
      currentPath = '$currentPath$segment/';
      final uri = Uri.parse(currentPath);
      final req = http.Request('MKCOL', uri)
        ..headers.addAll(_authHeaders(config));
      final streamed = await _send(req);
      final code = streamed.statusCode;
      await streamed.stream.drain<void>();

      // 200/201/204 created; 301/405/409 already exists on various WebDAV servers
      if (code == 200 ||
          code == 201 ||
          code == 204 ||
          code == 301 ||
          code == 405) {
        continue;
      }
      if (code == 401 || code == 403) {
        throw WebDavException(
          config.preset == WebDavPreset.jianguoyun
              ? '创建同步目录认证失败（HTTP $code）：请确认使用的是坚果云应用密码。'
              : '创建同步目录权限不足（HTTP $code）。',
          statusCode: code,
        );
      }
      // Some servers return 409 when parent exists or folder already exists; check via PROPFIND
      if (code == 409) {
        final checkReq = http.Request('PROPFIND', uri)
          ..headers.addAll(_authHeaders(config))
          ..headers['Depth'] = '0';
        final checkRes = await _send(checkReq);
        final checkCode = checkRes.statusCode;
        await checkRes.stream.drain<void>();
        if (checkCode == 200 || checkCode == 207) {
          continue;
        }
      }
      throw WebDavException(
        '无法创建远端同步目录（HTTP $code）。',
        statusCode: code,
      );
    }
  }

  Future<String?> downloadVault(WebDavConfig config) async {
    final fileUri = _requireFileUri(config);
    final req = http.Request('GET', fileUri)
      ..headers.addAll(_authHeaders(config));
    final streamed = await _send(req);
    final response = await http.Response.fromStream(streamed);

    if (response.statusCode == 200) {
      return utf8.decode(response.bodyBytes);
    }
    if (response.statusCode == 404) {
      return null;
    }
    if (response.statusCode == 401 || response.statusCode == 403) {
      throw WebDavException(
        '拉取远端保险库认证失败（HTTP ${response.statusCode}）。',
        statusCode: response.statusCode,
      );
    }
    throw WebDavException(
      '下载远端保险库失败（HTTP ${response.statusCode}）。',
      statusCode: response.statusCode,
    );
  }

  Future<void> uploadVault(WebDavConfig config, String encryptedPayload) async {
    final fileUri = _requireFileUri(config);
    final req = http.Request('PUT', fileUri)
      ..headers.addAll(_authHeaders(config))
      ..headers['Content-Type'] = 'application/octet-stream'
      ..bodyBytes = utf8.encode(encryptedPayload);

    final streamed = await _send(req);
    final code = streamed.statusCode;
    await streamed.stream.drain<void>();

    if (code == 200 || code == 201 || code == 204) {
      return;
    }
    if (code == 401 || code == 403) {
      throw WebDavException(
        '上传保险库认证或权限失败（HTTP $code）。',
        statusCode: code,
      );
    }
    throw WebDavException('上传远端保险库失败（HTTP $code）。', statusCode: code);
  }
}

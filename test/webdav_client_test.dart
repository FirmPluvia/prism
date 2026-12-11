import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:prism/core/models/webdav_config.dart';
import 'package:prism/core/sync/webdav_client.dart';

void main() {
  const testConfig = WebDavConfig(
    preset: WebDavPreset.jianguoyun,
    serverUrl: 'https://dav.example.com/dav/',
    username: 'user@example.com',
    password: 'app-password',
    remoteDirectory: 'PrismVault',
    remoteFileName: 'vault.prism',
  );

  group('WebDavClient', () {
    test('testConnection succeeds on 207 Multi-Status with Basic Auth', () async {
      final mock = MockClient((req) async {
        expect(req.method, 'PROPFIND');
        expect(req.headers['Depth'], '0');
        expect(req.headers['Authorization'], startsWith('Basic '));
        return http.Response('<multistatus/>', 207);
      });

      final client = WebDavClient(client: mock);
      final res = await client.testConnection(testConfig);
      expect(res.ok, isTrue);
      expect(res.statusCode, 207);
    });

    test('testConnection returns helpful hint on HTTP 401', () async {
      final mock = MockClient((req) async => http.Response('Unauthorized', 401));
      final client = WebDavClient(client: mock);
      final res = await client.testConnection(testConfig);
      expect(res.ok, isFalse);
      expect(res.statusCode, 401);
      expect(res.message, contains('第三方应用密码'));
    });

    test('ensureDirectory treats 201 and 405 as success', () async {
      final mock201 = MockClient((req) async {
        expect(req.method, 'MKCOL');
        return http.Response('', 201);
      });
      await WebDavClient(client: mock201).ensureDirectory(testConfig);

      final mock405 = MockClient((req) async => http.Response('', 405));
      await WebDavClient(client: mock405).ensureDirectory(testConfig);
    });

    test('downloadVault returns null on 404 and body on 200', () async {
      final mock404 = MockClient((req) async => http.Response('Not Found', 404));
      final missing = await WebDavClient(client: mock404).downloadVault(testConfig);
      expect(missing, isNull);

      final mock200 = MockClient(
        (req) async => http.Response.bytes(
          utf8.encode('{"format":"prism-vault"}'),
          200,
        ),
      );
      final content = await WebDavClient(client: mock200).downloadVault(testConfig);
      expect(content, '{"format":"prism-vault"}');
    });

    test('uploadVault sends PUT with octet-stream payload', () async {
      final mock = MockClient((req) async {
        expect(req.method, 'PUT');
        expect(req.url.toString(),
            'https://dav.example.com/dav/PrismVault/vault.prism');
        expect(req.body, '{"encrypted":true}');
        return http.Response('', 201);
      });

      await WebDavClient(client: mock)
          .uploadVault(testConfig, '{"encrypted":true}');
    });
  });
}

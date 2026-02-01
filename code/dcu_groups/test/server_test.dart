import 'dart:convert';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:dcu_groups/services/server/server.dart';

void main() {
  group('Server Tests', () {
    late Server server;

    void setupMockServer(Future<http.Response> Function(http.Request) handler) {
      server = Server.test(MockClient(handler));
    }

    test('Maps JSON data correctly', () async {
      setupMockServer((request) async {
        return http.Response(jsonEncode({'id': 101, 'name': 'John'}), 200);
      });

      final response = await server.get<String>(
        '/user',
        fromJson: (data) => data['name'] as String,
      );

      expect(response.ok, isTrue);
      expect(response.data, 'John');
    });

    test('Uses correct URL from BaseUrl enum', () async {
      setupMockServer((request) async {
        if (request.url.toString().startsWith('http://localhost:8082')) {
          return http.Response('{"status": "server_ok"}', 200);
        }
        return http.Response('{"status": "wrong_domain"}', 404);
      });

      final response = await server.get<Map<String, dynamic>>(
        '/api',
        base: BaseUrl.server,
      );

      expect(response.data!['status'], 'server_ok');
    });

    test('PUT sends JSON body and headers', () async {
      setupMockServer((request) async {
        final body = jsonDecode(request.body);
        if (body['update'] == 'yes' && 
            request.headers['Content-Type'] == 'application/json') {
          return http.Response('{}', 200);
        }
        return http.Response('{}', 400);
      });

      final response = await server.put<Map<String, dynamic>>(
        '/update',
        {'update': 'yes'},
      );

      expect(response.ok, isTrue);
    });

    test('PATCH request succeeds', () async {
      setupMockServer((request) async {
        return http.Response(jsonEncode({'patched': true}), 200);
      });

      final response = await server.patch<Map<String, dynamic>>(
        '/patch',
        {'field': 'new_value'},
      );

      expect(response.ok, isTrue);
      expect(response.data!['patched'], isTrue);
    });

    test('Catches network exceptions', () async {
      final mockClient = MockClient((request) async {
        throw Exception('No Internet');
      });
      server = Server.test(mockClient);

      final response = await server.get<dynamic>('/timeout');

      expect(response.ok, isFalse);
      expect(response.message, contains('No Internet'));
    });

    test('Handles 500 server errors', () async {
      setupMockServer((request) async {
        return http.Response('Internal Error', 500);
      });

      final response = await server.get<dynamic>('/fail');

      expect(response.ok, isFalse);
      expect(response.statusCode, 500);
      expect(response.message, 'Internal Error');
    });

    test('Fails on empty body for non-nullable types', () async {
      setupMockServer((request) async => http.Response('', 200));

      final response = await server.get<String>('/empty');

      expect(response.ok, isFalse);
      expect(response.message, 'Expected data but body was empty.');
    });

    test('Sends custom headers correctly', () async {
      setupMockServer((request) async {
        if (request.headers['X-Custom-Header'] == 'Flutter') {
          return http.Response('{"ok": true}', 200);
        }
        return http.Response('{"ok": false}', 400);
      });

      final response = await server.get<Map<String, dynamic>>(
        '/headers',
        headers: {'X-Custom-Header': 'Flutter'},
      );

      expect(response.ok, isTrue);
    });
  });
}
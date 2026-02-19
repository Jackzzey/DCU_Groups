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

    void stubJsonResponse(Map<String, dynamic> data, {int statusCode = 200}) {
      setupMockServer(
        (request) async => http.Response(jsonEncode(data), statusCode),
      );
    }

    test('1. Maps JSON data correctly', () async {
      stubJsonResponse({'id': 101, 'name': 'John'});
      final response = await server.get<String>(
        '/user',
        fromJson: (data) => data['name'] as String,
      );
      expect(response.ok, isTrue);
      expect(response.data, 'John');
    });

    test('2. Uses correct URL from BaseUrl enum without hardcoding', () async {
      final serverBase = BaseUrl.server.url;
      setupMockServer((request) async {
        if (request.url.toString().startsWith(serverBase)) {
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

    test('3. PUT sends JSON body and headers', () async {
      setupMockServer((request) async {
        final body = jsonDecode(request.body);
        final hasJsonHeader =
            request.headers['Content-Type'] == 'application/json';
        if (body['update'] == 'yes' && hasJsonHeader) {
          return http.Response('{}', 200);
        }
        return http.Response('{}', 400);
      });
      final response = await server.put<Map<String, dynamic>>('/update', {
        'update': 'yes',
      });
      expect(response.ok, isTrue);
    });

    test('4. PATCH request succeeds', () async {
      stubJsonResponse({'patched': true});
      final response = await server.patch<Map<String, dynamic>>('/patch', {
        'field': 'new_value',
      });
      expect(response.ok, isTrue);
      expect(response.data!['patched'], isTrue);
    });

    test('5. Catches network exceptions', () async {
      setupMockServer((request) async => throw Exception('No Internet'));
      final response = await server.get<dynamic>('/timeout');
      expect(response.ok, isFalse);
      expect(response.message, contains('No Internet'));
    });

    test('6. Handles server errors (500)', () async {
      setupMockServer((request) async => http.Response('Internal Error', 500));
      final response = await server.get<dynamic>('/fail');
      expect(response.ok, isFalse);
      expect(response.statusCode, 500);
      expect(response.message, 'Internal Error');
    });

    test('7. Fails on empty body for non-nullable types', () async {
      setupMockServer((request) async => http.Response('', 200));
      final response = await server.get<String>('/empty');
      expect(response.ok, isFalse);
      expect(response.message, 'Expected data but body was empty.');
    });

    test('8. Supports nullable types with empty bodies', () async {
      setupMockServer((request) async => http.Response('', 200));
      final response = await server.get<Map<String, dynamic>?>(
        '/nullable_empty',
      );
      expect(response.ok, isTrue);
      expect(response.data, isNull);
    });

    test('9. Sends custom headers correctly', () async {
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

    test('10. Handles malformed JSON gracefully', () async {
      setupMockServer((request) async => http.Response('{invalid_json}', 200));
      final response = await server.get<Map<String, dynamic>>('/malformed');
      expect(response.ok, isFalse);
      expect(response.message, contains('Parsing error'));
    });

    test(
      '11. POST sends correct data and resolves default Moodle base',
      () async {
        final moodleHost = Uri.parse(BaseUrl.moodle.url).host;
        setupMockServer((request) async {
          final body = jsonDecode(request.body);
          if (request.url.host == moodleHost && body['id'] == 1) {
            return http.Response(jsonEncode({'success': true}), 201);
          }
          return http.Response('Error', 400);
        });
        final response = await server.post<Map<String, dynamic>>('/create', {
          'id': 1,
        });
        expect(response.statusCode, 201);
        expect(response.data!['success'], isTrue);
      },
    );

    test('12. DELETE handles successful deletion with no body (204)', () async {
      setupMockServer((request) async => http.Response('', 204));
      final response = await server.delete<dynamic>('/resource/1');
      expect(response.statusCode, 204);
      expect(response.ok, isTrue);
    });

    test('13. Fails when decoded JSON cannot be cast to T', () async {
      setupMockServer(
        (request) async => http.Response(jsonEncode([1, 2, 3]), 200),
      );
      final response = await server.get<Map<String, dynamic>>('/wrong_type');
      expect(response.ok, isFalse);
      expect(response.message, contains('Parsing error'));
    });
  });
}

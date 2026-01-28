import 'dart:convert';
import 'package:dcu_groups/services/server/server.dart';
import 'package:test/test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

void main() {
  group('Server', () {
    test('GET returns ok ApiResponse with data on 200', () async {
      final client = MockClient((request) async {
        return http.Response(jsonEncode({'ok': true}), 200);
      });

      final server = Server.test(baseUrl: 'http://test', client: client);

      final response = await server.get<Map<String, dynamic>>(
        '/test',
        {'Authorization': 'Bearer token'},
      );

      expect(response.ok, true);
      expect(response.statusCode, 200);
      expect(response.data!['ok'], true);
    });

    test('GET returns error ApiResponse on non-200', () async {
      final client = MockClient((request) async {
        return http.Response('bad request', 400);
      });

      final server = Server.test(baseUrl: 'http://test', client: client);

      final response = await server.get<Map<String, dynamic>>(
        '/test',
        {'Authorization': 'Bearer token'},
      );

      expect(response.ok, false);
      expect(response.statusCode, 400);
      expect(response.data, isNull);
    });

    test('POST returns ok ApiResponse with decoded data', () async {
      final client = MockClient((request) async {
        return http.Response(jsonEncode({'created': true}), 201);
      });

      final server = Server.test(baseUrl: 'http://test', client: client);

      final response = await server.post<Map<String, dynamic>>(
        '/test',
        {'a': 1},
        headers: {'Authorization': 'Bearer token'},
      );

      expect(response.ok, true);
      expect(response.statusCode, 201);
      expect(response.data!['created'], true);
    });

    test('POST returns error ApiResponse on failure', () async {
      final client = MockClient((request) async {
        return http.Response('error', 500);
      });

      final server = Server.test(baseUrl: 'http://test', client: client);

      final response = await server.post<Map<String, dynamic>>(
        '/test',
        {'a': 1},
      );

      expect(response.ok, false);
      expect(response.statusCode, 500);
      expect(response.data, isNull);
    });

    test('DELETE returns ok ApiResponse on 204', () async {
      final client = MockClient((request) async {
        return http.Response('', 204);
      });

      final server = Server.test(baseUrl: 'http://test', client: client);

      final response = await server.delete<void>(
        '/test',
      );

      expect(response.ok, true);
      expect(response.statusCode, 204);
    });

    test('PUT returns ok ApiResponse with data on 200', () async {
      final client = MockClient((request) async {
        return http.Response(jsonEncode({'updated': true}), 200);
      });

      final server = Server.test(baseUrl: 'http://test', client: client);

      final response = await server.put<Map<String, dynamic>>(
        '/test',
        {'a': 1},
      );

      expect(response.ok, true);
      expect(response.statusCode, 200);
      expect(response.data!['updated'], true);
    });

    test('PUT returns error ApiResponse on failure', () async {
      final client = MockClient((request) async {
        return http.Response('error', 500);
      });

      final server = Server.test(baseUrl: 'http://test', client: client);

      final response = await server.put<Map<String, dynamic>>(
        '/test',
        {'a': 1},
      );

      expect(response.ok, false);
      expect(response.statusCode, 500);
      expect(response.data, isNull);
    });
  });
}

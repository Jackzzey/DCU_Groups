import 'dart:convert';
import 'dart:developer' as dev;
import 'package:dcu_groups/services/server/reponse.dart';
import 'package:http/http.dart' as http;

class Server {
  final String baseUrl;
  final http.Client _client;

  Server._internal(this.baseUrl, this._client);

  static final Server _instance = Server._internal(
    'http://localhost:8082',
    http.Client(),
  );

  static Server get instance => _instance;

  factory Server.test({required String baseUrl, required http.Client client}) {
    return Server._internal(baseUrl, client);
  }

  Future<ApiResponse<T>> get<T>(
    String endpoint,
    Map<String, String>? headers, {
    T Function(dynamic data)? fromJson,
  }) async {
    final url = Uri.parse('$baseUrl$endpoint');
    dev.log('GET $url', name: 'Server');

    try {
      final response = await _client.get(url, headers: headers);
      dev.log(
        'Response ${response.statusCode}: ${response.body}',
        name: 'Server',
      );

      if (response.statusCode == 200) {
        if (response.body.isEmpty) {
          return ApiResponse.error(
            statusCode: response.statusCode,
            message: 'Empty response body',
          );
        }

        final decoded = jsonDecode(response.body);

        if (decoded == null) {
          return ApiResponse.error(
            statusCode: response.statusCode,
            message: 'Decoded JSON is null',
          );
        }

        final result = fromJson != null ? fromJson(decoded) : decoded as T;

        return ApiResponse.success(result, statusCode: response.statusCode);
      }

      return ApiResponse.error(
        statusCode: response.statusCode,
        message: response.body,
      );
    } catch (e) {
      return ApiResponse.error(message: e.toString());
    }
  }

  Future<ApiResponse<T>> post<T>(
    String endpoint,
    Map<String, dynamic> data, {
    Map<String, String>? headers,
    T Function(dynamic data)? fromJson,
  }) async {
    final url = Uri.parse('$baseUrl$endpoint');
    dev.log('POST $url → $data', name: 'Server');

    try {
      final response = await _client.post(
        url,
        headers: headers ?? {'Content-Type': 'application/json'},
        body: jsonEncode(data),
      );

      dev.log(
        'Response ${response.statusCode}: ${response.body}',
        name: 'Server',
      );

      if (response.statusCode == 200 || response.statusCode == 201) {
        if (response.body.isEmpty) {
          return ApiResponse.error(
            statusCode: response.statusCode,
            message: 'Empty response body',
          );
        }

        final decoded = jsonDecode(response.body);
        final result = fromJson != null ? fromJson(decoded) : decoded as T;

        return ApiResponse.success(result, statusCode: response.statusCode);
      }

      return ApiResponse.error(
        statusCode: response.statusCode,
        message: response.body,
      );
    } catch (e) {
      return ApiResponse.error(message: e.toString());
    }
  }

  Future<ApiResponse<T>> patch<T>(
    String endpoint,
    Map<String, dynamic> data, {
    Map<String, String>? headers,
    T Function(dynamic data)? fromJson,
  }) async {
    final url = Uri.parse('$baseUrl$endpoint');
    dev.log('PATCH $url → $data', name: 'Server');

    try {
      final response = await _client.patch(
        url,
        headers: headers ?? {'Content-Type': 'application/json'},
        body: jsonEncode(data),
      );

      dev.log(
        'Response ${response.statusCode}: ${response.body}',
        name: 'Server',
      );

      if (response.statusCode == 200) {
        if (response.body.isEmpty) {
          return ApiResponse.error(
            statusCode: response.statusCode,
            message: 'Empty response body',
          );
        }
        final decoded = jsonDecode(response.body);
        final result = fromJson != null ? fromJson(decoded) : decoded as T;
        return ApiResponse.success(result, statusCode: response.statusCode);
      }

      return ApiResponse.error(
        statusCode: response.statusCode,
        message: response.body,
      );
    } catch (e) {
      return ApiResponse.error(message: e.toString());
    }
  }

  Future<ApiResponse<T>> put<T>(
    String endpoint,
    Map<String, dynamic> data, {
    Map<String, String>? headers,
    T Function(dynamic data)? fromJson,
  }) async {
    final url = Uri.parse('$baseUrl$endpoint');
    dev.log('PUT $url → $data', name: 'Server');

    try {
      final response = await _client.put(
        url,
        headers: headers ?? {'Content-Type': 'application/json'},
        body: jsonEncode(data),
      );

      dev.log(
        'Response ${response.statusCode}: ${response.body}',
        name: 'Server',
      );

      if (response.statusCode == 200) {
        if (response.body.isEmpty) {
          return ApiResponse.error(
            statusCode: response.statusCode,
            message: 'Empty response body',
          );
        }
        final decoded = jsonDecode(response.body);
        final result = fromJson != null ? fromJson(decoded) : decoded as T;
        return ApiResponse.success(result, statusCode: response.statusCode);
      }

      return ApiResponse.error(
        statusCode: response.statusCode,
        message: response.body,
      );
    } catch (e) {
      return ApiResponse.error(message: e.toString());
    }
  }

  Future<ApiResponse<T>> delete<T>(
    String endpoint, {
    Map<String, String>? headers,
    T Function(dynamic data)? fromJson,
  }) async {
    final url = Uri.parse('$baseUrl$endpoint');
    dev.log('DELETE $url', name: 'Server');

    try {
      final response = await _client.delete(url, headers: headers);
      dev.log(
        'Response ${response.statusCode}: ${response.body}',
        name: 'Server',
      );

      if (response.statusCode == 200 || response.statusCode == 204) {
        if (response.body.isNotEmpty) {
          final decoded = jsonDecode(response.body);
          final result = fromJson != null ? fromJson(decoded) : decoded as T;
          return ApiResponse.success(result, statusCode: response.statusCode);
        }
        return ApiResponse.success(null as T, statusCode: response.statusCode);
      }

      return ApiResponse.error(
        statusCode: response.statusCode,
        message: response.body,
      );
    } catch (e) {
      return ApiResponse.error(message: e.toString());
    }
  }
}

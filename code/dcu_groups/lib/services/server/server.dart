import 'dart:convert';
import 'dart:developer' as dev;
import 'package:dcu_groups/services/server/response.dart';
import 'package:http/http.dart' as http;
import 'package:meta/meta.dart';

import 'client_stub.dart' if (dart.library.js_interop) 'client_web.dart';

enum BaseUrl {
  server,
  moodle;

  String get url {
    switch (this) {
      case BaseUrl.server:
        return const String.fromEnvironment(
          'SERVER_URL',
          defaultValue: 'https://dcu-groups.eu/',
        );
      case BaseUrl.moodle:
        return const String.fromEnvironment(
          'MOODLE_URL',
          defaultValue: 'https://dcu-groups.eu/moodle',
        );
    }
  }
}

class Server {
  final http.Client _client;

  Server._internal(this._client);

  @visibleForTesting
  Server.test(this._client);

  static final Server _instance = Server._internal(getPlatformClient());

  static Server get instance => _instance;
  final timeout = const Duration(seconds: 15);

  Uri _resolveUrl(String endpoint, BaseUrl? base) {
    final baseUrl = (base ?? BaseUrl.moodle).url;
    return Uri.parse('$baseUrl$endpoint');
  }

  Future<ApiResponse<T>> get<T>(
    String endpoint, {
    Map<String, String>? headers,
    T Function(dynamic data)? fromJson,
    BaseUrl? base,
  }) async {
    final url = _resolveUrl(endpoint, base);
    dev.log('GET $url', name: 'Server');
    try {
      final response = await _client
          .get(url, headers: headers)
          .timeout(timeout);
      return _handleResponse<T>(response, fromJson);
    } catch (e) {
      return ApiResponse.error(message: e.toString());
    }
  }

  Future<ApiResponse<T>> post<T>(
    String endpoint,
    Map<String, dynamic> data, {
    Map<String, String>? headers,
    T Function(dynamic data)? fromJson,
    BaseUrl? base,
  }) async {
    final url = _resolveUrl(endpoint, base);
    dev.log('POST $url', name: 'Server');
    try {
      final response = await _client
          .post(
            url,
            headers: headers ?? {'Content-Type': 'application/json'},
            body: jsonEncode(data),
          )
          .timeout(timeout);
      return _handleResponse<T>(response, fromJson);
    } catch (e) {
      return ApiResponse.error(message: e.toString());
    }
  }

  Future<ApiResponse<T>> put<T>(
    String endpoint,
    Map<String, dynamic> data, {
    Map<String, String>? headers,
    T Function(dynamic data)? fromJson,
    BaseUrl? base,
  }) async {
    final url = _resolveUrl(endpoint, base);
    try {
      final response = await _client
          .put(
            url,
            headers: headers ?? {'Content-Type': 'application/json'},
            body: jsonEncode(data),
          )
          .timeout(timeout);
      return _handleResponse<T>(response, fromJson);
    } catch (e) {
      return ApiResponse.error(message: e.toString());
    }
  }

  Future<ApiResponse<T>> patch<T>(
    String endpoint,
    Map<String, dynamic> data, {
    Map<String, String>? headers,
    T Function(dynamic data)? fromJson,
    BaseUrl? base,
  }) async {
    final url = _resolveUrl(endpoint, base);
    try {
      final response = await _client
          .patch(
            url,
            headers: headers ?? {'Content-Type': 'application/json'},
            body: jsonEncode(data),
          )
          .timeout(timeout);
      return _handleResponse<T>(response, fromJson);
    } catch (e) {
      return ApiResponse.error(message: e.toString());
    }
  }

  Future<ApiResponse<T>> delete<T>(
    String endpoint, {
    Map<String, String>? headers,
    T Function(dynamic data)? fromJson,
    BaseUrl? base,
  }) async {
    final url = _resolveUrl(endpoint, base);
    try {
      final response = await _client
          .delete(url, headers: headers)
          .timeout(timeout);
      return _handleResponse<T>(response, fromJson);
    } catch (e) {
      return ApiResponse.error(message: e.toString());
    }
  }

  ApiResponse<T> _handleResponse<T>(
    http.Response response,
    T Function(dynamic data)? fromJson,
  ) {
    dev.log(
      'Response ${response.statusCode}: ${response.body}',
      name: 'Server',
    );

    final bool isSuccess =
        response.statusCode >= 200 && response.statusCode < 300;

    if (isSuccess) {
      if (response.body.isEmpty) {
        if (T == dynamic || T == Object || _isNullable<T>()) {
          return ApiResponse.success(
            null as T,
            statusCode: response.statusCode,
          );
        }
        return ApiResponse.error(
          statusCode: response.statusCode,
          message: "Expected data but body was empty.",
        );
      }

      try {
        final decoded = jsonDecode(response.body);
        final T result = fromJson != null ? fromJson(decoded) : decoded as T;
        return ApiResponse.success(result, statusCode: response.statusCode);
      } catch (e) {
        return ApiResponse.error(
          statusCode: response.statusCode,
          message: "Parsing error: $e",
        );
      }
    }

    return ApiResponse.error(
      statusCode: response.statusCode,
      message: response.body,
    );
  }

  bool _isNullable<T>() => null is T;
}

import 'dart:developer' as dev;
import 'package:dcu_groups/services/server/server.dart';
import 'package:dcu_groups/services/auth/auth.dart';

class UserDatabaseService {
  final Server server;
  final AuthService auth;

  UserDatabaseService({required this.server, required this.auth});

  Future<T?> _wrap<T>(
    Future<T?> Function() fn, {
    required String logLabel,
  }) async {
    try {
      return await fn();
    } catch (e) {
      dev.log(
        'UserDatabase error during $logLabel: $e',
        name: 'UserDatabase',
        level: 1000,
      );
      return null;
    }
  }

  Future<Map<String, String>> _getHeaders() async {
    final idToken = await auth.getIdToken();
    return {
      'Content-Type': 'application/json',
      'Authorization': 'Bearer $idToken',
    };
  }

  Future<Map<String, dynamic>?> getCurrentUser() async {
    return await _wrap(() async {
      final response = await server.get<Map<String, dynamic>>(
        '/api/users/me/',
        headers: await _getHeaders(),
        base: BaseUrl.server,
      );
      final data = response.data;
      return (response.ok && data != null) ? data : null;
    }, logLabel: 'getCurrentUser');
  }

  Future<Map<String, dynamic>?> updateCurrentUser(
    Map<String, dynamic> userData,
  ) async {
    return await _wrap(() async {
      final response = await server.patch<Map<String, dynamic>>(
        '/api/users/me/',
        userData,
        headers: await _getHeaders(),
        base: BaseUrl.server,
      );
      final data = response.data;
      return (response.ok && data != null) ? data : null;
    }, logLabel: 'updateCurrentUser');
  }

  Future<Map<String, dynamic>?> createUser(
    Map<String, dynamic> userData,
  ) async {
    return await _wrap(() async {
      final response = await server.post<Map<String, dynamic>>(
        '/api/users/',
        userData,
        headers: await _getHeaders(),
        base: BaseUrl.server,
      );
      final data = response.data;
      return (response.ok && data != null) ? data : null;
    }, logLabel: 'createUser');
  }

  Future<List<Map<String, dynamic>>> searchUsers(String query) async {
    final result = await _wrap(() async {
      final uri = Uri(
        path: '/api/users/search/',
        queryParameters: {'q': query},
      ).toString();
      
      final response = await server.get<List<dynamic>>(
        uri,
        headers: await _getHeaders(),
        base: BaseUrl.server,
      );
      final data = response.data;
      if (response.ok && data != null) {
        return data.cast<Map<String, dynamic>>();
      }
      return null;
    }, logLabel: 'searchUsers');
    return result ?? [];
  }
}

class UserDatabase {
  UserDatabase._();

  static final UserDatabaseService _service = UserDatabaseService(
    server: Server.instance,
    auth: Auth.instance,
  );

  static UserDatabaseService get instance => _service;

  static Future<Map<String, dynamic>?> getCurrentUser() =>
      _service.getCurrentUser();

  static Future<Map<String, dynamic>?> updateCurrentUser(
    Map<String, dynamic> userData,
  ) =>
      _service.updateCurrentUser(userData);

  static Future<Map<String, dynamic>?> createUser(
    Map<String, dynamic> userData,
  ) =>
      _service.createUser(userData);

  static Future<List<Map<String, dynamic>>> searchUsers(String query) =>
      _service.searchUsers(query);
}
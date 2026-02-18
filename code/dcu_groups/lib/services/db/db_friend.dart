import 'dart:developer' as dev;
import 'package:dcu_groups/services/server/server.dart';
import 'package:dcu_groups/services/auth/auth.dart';

class FriendDatabaseService {
  final Server server;
  final AuthService auth;

  FriendDatabaseService({required this.server, required this.auth});

  Future<T?> _wrap<T>(
    Future<T?> Function() fn, {
    required String logLabel,
  }) async {
    try {
      return await fn();
    } catch (e) {
      dev.log(
        'FriendDatabase error during $logLabel: $e',
        name: 'FriendDatabase',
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

  Future<List<Map<String, dynamic>>> getFriends() async {
    final result = await _wrap(() async {
      final response = await server.get<List<dynamic>>(
        '/api/users/me/friends/',
        headers: await _getHeaders(),
        base: BaseUrl.server,
      );
      final data = response.data;
      if (response.ok && data != null) {
        return data.cast<Map<String, dynamic>>();
      }
      return null;
    }, logLabel: 'getFriends');
    return result ?? [];
  }

  Future<bool> removeFriend(String friendUid) async {
    final response = await server.delete<dynamic>(
      '/api/users/me/friends/$friendUid/',
      headers: await _getHeaders(),
      base: BaseUrl.server,
    );
    return response.ok;
  }

  Future<Map<String, dynamic>?> sendFriendRequest(String toUserUid) async {
    return await _wrap(() async {
      final body = {'to_user_firebase_uid': toUserUid};
      final response = await server.post<Map<String, dynamic>>(
        '/api/friend-requests/send/',
        body,
        headers: await _getHeaders(),
        base: BaseUrl.server,
      );
      final data = response.data;
      return (response.ok && data != null) ? data : null;
    }, logLabel: 'sendFriendRequest');
  }

  Future<bool> acceptFriendRequest(int requestId) async {
    final response = await server.post<dynamic>(
      '/api/friend-requests/$requestId/accept/',
      {},
      headers: await _getHeaders(),
      base: BaseUrl.server,
    );
    return response.ok;
  }

  Future<bool> rejectFriendRequest(int requestId) async {
    final response = await server.post<dynamic>(
      '/api/friend-requests/$requestId/reject/',
      {},
      headers: await _getHeaders(),
      base: BaseUrl.server,
    );
    return response.ok;
  }

  Future<bool> cancelFriendRequest(int requestId) async {
    final response = await server.delete<dynamic>(
      '/api/friend-requests/$requestId/cancel/',
      headers: await _getHeaders(),
      base: BaseUrl.server,
    );
    return response.ok;
  }

  Future<List<Map<String, dynamic>>> getReceivedFriendRequests() async {
    final result = await _wrap(() async {
      final response = await server.get<List<dynamic>>(
        '/api/friend-requests/received/',
        headers: await _getHeaders(),
        base: BaseUrl.server,
      );
      final data = response.data;
      if (response.ok && data != null) {
        return data.cast<Map<String, dynamic>>();
      }
      return null;
    }, logLabel: 'getReceivedFriendRequests');
    return result ?? [];
  }

  Future<List<Map<String, dynamic>>> getSentFriendRequests() async {
    final result = await _wrap(() async {
      final response = await server.get<List<dynamic>>(
        '/api/friend-requests/sent/',
        headers: await _getHeaders(),
        base: BaseUrl.server,
      );
      final data = response.data;
      if (response.ok && data != null) {
        return data.cast<Map<String, dynamic>>();
      }
      return null;
    }, logLabel: 'getSentFriendRequests');
    return result ?? [];
  }

  Future<List<Map<String, dynamic>>> getReceivedRequestsViaUser() async {
    final result = await _wrap(() async {
      final response = await server.get<List<dynamic>>(
        '/api/users/me/friend-requests/received/',
        headers: await _getHeaders(),
        base: BaseUrl.server,
      );
      final data = response.data;
      if (response.ok && data != null) {
        return data.cast<Map<String, dynamic>>();
      }
      return null;
    }, logLabel: 'getReceivedRequestsViaUser');
    return result ?? [];
  }

  Future<List<Map<String, dynamic>>> getSentRequestsViaUser() async {
    final result = await _wrap(() async {
      final response = await server.get<List<dynamic>>(
        '/api/users/me/friend-requests/sent/',
        headers: await _getHeaders(),
        base: BaseUrl.server,
      );
      final data = response.data;
      if (response.ok && data != null) {
        return data.cast<Map<String, dynamic>>();
      }
      return null;
    }, logLabel: 'getSentRequestsViaUser');
    return result ?? [];
  }
}

class FriendDatabase {
  FriendDatabase._();

  static final FriendDatabaseService _service = FriendDatabaseService(
    server: Server.instance,
    auth: Auth.instance,
  );

  static FriendDatabaseService get instance => _service;

  static Future<List<Map<String, dynamic>>> getFriends() =>
      _service.getFriends();

  static Future<bool> removeFriend(String friendUid) =>
      _service.removeFriend(friendUid);

  static Future<Map<String, dynamic>?> sendFriendRequest(String toUserUid) =>
      _service.sendFriendRequest(toUserUid);

  static Future<bool> acceptFriendRequest(int requestId) =>
      _service.acceptFriendRequest(requestId);

  static Future<bool> rejectFriendRequest(int requestId) =>
      _service.rejectFriendRequest(requestId);

  static Future<bool> cancelFriendRequest(int requestId) =>
      _service.cancelFriendRequest(requestId);

  static Future<List<Map<String, dynamic>>> getReceivedFriendRequests() =>
      _service.getReceivedFriendRequests();

  static Future<List<Map<String, dynamic>>> getSentFriendRequests() =>
      _service.getSentFriendRequests();

  static Future<List<Map<String, dynamic>>> getReceivedRequestsViaUser() =>
      _service.getReceivedRequestsViaUser();

  static Future<List<Map<String, dynamic>>> getSentRequestsViaUser() =>
      _service.getSentRequestsViaUser();
}
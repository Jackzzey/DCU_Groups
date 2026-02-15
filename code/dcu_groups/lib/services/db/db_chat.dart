import 'dart:developer' as dev;
import 'package:dcu_groups/services/db/models/models.dart' as group_models;
import 'package:dcu_groups/services/server/server.dart';
import 'package:dcu_groups/services/auth/auth.dart';

class ChatDatabaseService {
  final Server server;
  final AuthService auth;

  ChatDatabaseService({required this.server, required this.auth});

  Future<T?> _wrap<T>(
    Future<T?> Function() fn, {
    required String logLabel,
  }) async {
    try {
      return await fn();
    } catch (e) {
      dev.log(
        'ChatDatabase error during $logLabel: $e',
        name: 'ChatDatabase',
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

  Future<group_models.GroupChat?> getGroupChat(int groupId) async {
    return await _wrap(() async {
      final response = await server.get<Map<String, dynamic>>(
        '/api/groups/$groupId/chat/',
        headers: await _getHeaders(),
        base: BaseUrl.server,
      );
      final data = response.data;
      return (response.ok && data != null)
          ? group_models.GroupChat.fromJson(data)
          : null;
    }, logLabel: 'getGroupChat');
  }

  Future<group_models.GroupChat?> getChatById(int chatId) async {
    return await _wrap(() async {
      final response = await server.get<Map<String, dynamic>>(
        '/api/chats/$chatId/',
        headers: await _getHeaders(),
        base: BaseUrl.server,
      );
      final data = response.data;
      return (response.ok && data != null)
          ? group_models.GroupChat.fromJson(data)
          : null;
    }, logLabel: 'getChatById');
  }

  Future<List<group_models.GroupChat>> getAllChats() async {
    final result = await _wrap(() async {
      final response = await server.get<List<dynamic>>(
        '/api/chats/',
        headers: await _getHeaders(),
        base: BaseUrl.server,
      );
      final data = response.data;
      if (response.ok && data != null) {
        return data.map((j) => group_models.GroupChat.fromJson(j)).toList();
      }
      return null;
    }, logLabel: 'getAllChats');
    return result ?? [];
  }

  Future<Map<String, dynamic>?> getGroupChatMessages({
    required int groupId,
    int limit = 50,
    int offset = 0,
  }) async {
    return await _wrap(() async {
      final uri = Uri(
        path: '/api/groups/$groupId/chat/messages/',
        queryParameters: {
          'limit': limit.toString(),
          'offset': offset.toString(),
        },
      ).toString();
      
      final response = await server.get<Map<String, dynamic>>(
        uri,
        headers: await _getHeaders(),
        base: BaseUrl.server,
      );
      final data = response.data;
      
      if (response.ok && data != null) {
        return {
          'messages': (data['messages'] as List)
              .map((j) => group_models.Message.fromJson(j))
              .toList(),
          'has_more': data['has_more'] ?? false,
          'chat_id': data['chat_id'],
          'group_id': data['group_id'],
          'group_name': data['group_name'],
        };
      }
      return null;
    }, logLabel: 'getGroupChatMessages');
  }

  Future<Map<String, dynamic>?> getChatMessages({
    required int chatId,
    int limit = 50,
    int offset = 0,
  }) async {
    return await _wrap(() async {
      final uri = Uri(
        path: '/api/chats/$chatId/messages/',
        queryParameters: {
          'limit': limit.toString(),
          'offset': offset.toString(),
        },
      ).toString();
      
      final response = await server.get<Map<String, dynamic>>(
        uri,
        headers: await _getHeaders(),
        base: BaseUrl.server,
      );
      final data = response.data;
      
      if (response.ok && data != null) {
        return {
          'messages': (data['messages'] as List)
              .map((j) => group_models.Message.fromJson(j))
              .toList(),
          'has_more': data['has_more'] ?? false,
          'chat_id': data['chat_id'],
          'group_id': data['group_id'],
          'group_name': data['group_name'],
        };
      }
      return null;
    }, logLabel: 'getChatMessages');
  }

  Future<group_models.Message?> sendMessageToGroup({
    required int groupId,
    required String content,
  }) async {
    return await _wrap(() async {
      final body = {'content': content};
      final response = await server.post<Map<String, dynamic>>(
        '/api/groups/$groupId/chat/messages/',
        body,
        headers: await _getHeaders(),
        base: BaseUrl.server,
      );
      final data = response.data;
      return (response.ok && data != null)
          ? group_models.Message.fromJson(data)
          : null;
    }, logLabel: 'sendMessageToGroup');
  }

  Future<group_models.Message?> sendMessageToChat({
    required int chatId,
    required String content,
  }) async {
    return await _wrap(() async {
      final body = {'content': content};
      final response = await server.post<Map<String, dynamic>>(
        '/api/chats/$chatId/messages/',
        body,
        headers: await _getHeaders(),
        base: BaseUrl.server,
      );
      final data = response.data;
      return (response.ok && data != null)
          ? group_models.Message.fromJson(data)
          : null;
    }, logLabel: 'sendMessageToChat');
  }

  Future<bool> deleteMessage(int messageId) async {
    final response = await server.delete<dynamic>(
      '/api/messages/$messageId/delete_message/',
      headers: await _getHeaders(),
      base: BaseUrl.server,
    );
    return response.ok;
  }
}

class ChatDatabase {
  ChatDatabase._();

  static final ChatDatabaseService _service = ChatDatabaseService(
    server: Server.instance,
    auth: Auth.instance,
  );

  static ChatDatabaseService get instance => _service;

  static Future<group_models.GroupChat?> getGroupChat(int groupId) =>
      _service.getGroupChat(groupId);
  
  static Future<group_models.GroupChat?> getChatById(int chatId) =>
      _service.getChatById(chatId);
  
  static Future<List<group_models.GroupChat>> getAllChats() =>
      _service.getAllChats();

  static Future<Map<String, dynamic>?> getGroupChatMessages({
    required int groupId,
    int limit = 50,
    int offset = 0,
  }) => _service.getGroupChatMessages(
        groupId: groupId,
        limit: limit,
        offset: offset,
      );

  static Future<Map<String, dynamic>?> getChatMessages({
    required int chatId,
    int limit = 50,
    int offset = 0,
  }) => _service.getChatMessages(
        chatId: chatId,
        limit: limit,
        offset: offset,
      );

  static Future<group_models.Message?> sendMessageToGroup({
    required int groupId,
    required String content,
  }) => _service.sendMessageToGroup(
        groupId: groupId,
        content: content,
      );

  static Future<group_models.Message?> sendMessageToChat({
    required int chatId,
    required String content,
  }) => _service.sendMessageToChat(
        chatId: chatId,
        content: content,
      );

  static Future<bool> deleteMessage(int messageId) =>
      _service.deleteMessage(messageId);
}
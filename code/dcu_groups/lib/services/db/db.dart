import 'dart:developer' as dev;
import 'package:dcu_groups/services/server/server.dart';
import 'package:dcu_groups/services/auth/auth.dart';
import 'package:dcu_groups/services/db/models/models.dart';

import 'db_chat.dart';
import 'db_group.dart';
import 'db_user.dart';
import 'db_friend.dart';

class DB {
  DB._();

  static GroupDatabaseService? _groupService;
  static ChatDatabaseService? _chatService;
  static FriendDatabaseService? _friendService;
  static UserDatabaseService? _userService;

  static void _ensureInitialized() {
    _groupService ??= GroupDatabaseService(
      server: Server.instance,
      auth: Auth.instance,
    );
    _chatService ??= ChatDatabaseService(
      server: Server.instance,
      auth: Auth.instance,
    );
    _friendService ??= FriendDatabaseService(
      server: Server.instance,
      auth: Auth.instance,
    );
    _userService ??= UserDatabaseService(
      server: Server.instance,
      auth: Auth.instance,
    );
  }

  static GroupDatabaseService get groups {
    _ensureInitialized();
    return _groupService!;
  }

  static ChatDatabaseService get chats {
    _ensureInitialized();
    return _chatService!;
  }

  static FriendDatabaseService get friends {
    _ensureInitialized();
    return _friendService!;
  }

  static UserDatabaseService get users {
    _ensureInitialized();
    return _userService!;
  }

  static Future<T?> execute<T>(
    Future<T?> Function() operation, {
    String? logLabel,
    T? fallback,
  }) async {
    try {
      final result = await operation();
      if (logLabel != null) {
        dev.log('Success: $logLabel', name: 'DB');
      }
      return result;
    } catch (e) {
      if (logLabel != null) {
        dev.log('Error in $logLabel: $e', name: 'DB', level: 1000);
      }
      return fallback;
    }
  }

  static Future<Map<String, dynamic>> getUserWithGroups(String userId) async {
    final user = await users.getCurrentUser();
    final ownedGroups = await groups.getOwnedGroups();
    final joinedGroups = await groups.getJoinedGroups();

    return {
      'user': user,
      'owned_groups': ownedGroups,
      'joined_groups': joinedGroups,
      'total_groups': (ownedGroups.length + joinedGroups.length),
    };
  }

  static Future<Map<String, dynamic>> getGroupWithChat(int groupId) async {
    final group = await groups.getGroup(groupId);
    final chat = await chats.getGroupChat(groupId);

    return {
      'group': group,
      'chat': chat,
    };
  }

  static Future<List<Message>> loadMoreMessages({
    required int chatId,
    required int currentCount,
    int batchSize = 50,
  }) async {
    final result = await chats.getChatMessages(
      chatId: chatId,
      limit: batchSize,
      offset: currentCount,
    );

    return result?['messages'] ?? [];
  }

  static Future<Map<String, dynamic>> getSocialData() async {
    final friendsList = await friends.getFriends();
    final receivedRequests = await friends.getReceivedFriendRequests();
    final sentRequests = await friends.getSentFriendRequests();

    return {
      'friends': friendsList,
      'received_requests': receivedRequests,
      'sent_requests': sentRequests,
      'friend_count': friendsList.length,
      'pending_requests': receivedRequests.length,
    };
  }

  static Future<bool> handleFriendRequest({
    required int requestId,
    required bool accept,
  }) async {
    if (accept) {
      return await friends.acceptFriendRequest(requestId);
    } else {
      return await friends.rejectFriendRequest(requestId);
    }
  }

  static Future<List<Group>> searchGroups({
    String? query,
    GroupType? type,
    List<int>? categoryIds,
  }) async {
    return await groups.getGroups(
      type: type,
      categoryIds: categoryIds,
    );
  }

  static Future<Map<String, dynamic>> getDashboardData() async {
    final user = await users.getCurrentUser();
    final ownedGroups = await groups.getOwnedGroups();
    final joinedGroups = await groups.getJoinedGroups();
    final suggestedGroups = await groups.getSuggestedGroups();
    final friendsList = await friends.getFriends();
    final pendingRequests = await friends.getReceivedFriendRequests();

    return {
      'user': user,
      'owned_groups': ownedGroups,
      'joined_groups': joinedGroups,
      'suggested_groups': suggestedGroups,
      'friends': friendsList,
      'pending_friend_requests': pendingRequests,
      'stats': {
        'total_groups': ownedGroups.length + joinedGroups.length,
        'owned_count': ownedGroups.length,
        'joined_count': joinedGroups.length,
        'friend_count': friendsList.length,
        'pending_requests': pendingRequests.length,
      }
    };
  }

  static Future<List<GroupChat>> getRecentChats({int limit = 10}) async {
    final allChats = await chats.getAllChats();
    allChats.sort((a, b) => b.createdAt.compareTo(a.createdAt));
    return allChats.take(limit).toList();
  }

  static Future<bool> isUserFriend(String userId) async {
    final friendsList = await friends.getFriends();
    return friendsList.any((f) => f['firebase_uid'] == userId);
  }

  static Future<bool> hasPendingFriendRequest(String userId) async {
    final sent = await friends.getSentFriendRequests();
    final received = await friends.getReceivedFriendRequests();

    return sent.any((r) => r['to_user'] == userId) ||
        received.any((r) => r['from_user'] == userId);
  }

  static Future<bool> isGroupMember(int groupId) async {
    final group = await groups.getGroup(groupId);
    if (group == null) return false;

    final user = await users.getCurrentUser();
    if (user == null) return false;

    return group.members.any((m) => m.userId == user['firebase_uid']);
  }

  static Future<bool> isGroupLeader(int groupId) async {
    final group = await groups.getGroup(groupId);
    if (group == null) return false;

    final user = await users.getCurrentUser();
    if (user == null) return false;

    return group.leaderId == user['firebase_uid'];
  }

  static Future<void> batchOperation(
    List<Future<dynamic> Function()> operations,
  ) async {
    try {
      await Future.wait(operations.map((op) => op()));
      dev.log('Batch operation completed', name: 'DB');
    } catch (e) {
      dev.log('Batch operation failed: $e', name: 'DB', level: 1000);
    }
  }

  static void reset() {
    _groupService = null;
    _chatService = null;
    _friendService = null;
    _userService = null;
    dev.log('Database services reset', name: 'DB');
  }

  static void dispose() {
    reset();
    dev.log('Database disposed', name: 'DB');
  }
}
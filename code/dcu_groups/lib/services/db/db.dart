import 'dart:developer' as dev;
import 'package:dcu_groups/services/db/models/group.dart' as group_models;
import 'package:dcu_groups/services/server/server.dart';
import 'package:dcu_groups/services/auth/auth.dart';

class GroupDatabase {
  static final GroupDatabase _instance = GroupDatabase._internal();
  factory GroupDatabase() => _instance;
  GroupDatabase._internal();

  static GroupDatabase get instance => _instance;

  Future<Map<String, String>> _getHeaders() async {
    final idToken = await Auth.getIdToken();
    return {
      'Content-Type': 'application/json',
      'Authorization': 'Bearer $idToken',
    };
  }

  Future<List<group_models.Category>> getCategories() async {
    try {
      final headers = await _getHeaders();
      final response = await Server.instance.get<List<dynamic>>(
        '/api/categories/',
        base: BaseUrl.server,
        headers: headers,
      );

      if (response.ok && response.data != null) {
        return response.data!
            .map((json) => group_models.Category.fromJson(json))
            .toList();
      }

      dev.log(
        'Failed to fetch categories: ${response.message}',
        name: 'GroupDatabase',
      );
      return [];
    } catch (e) {
      dev.log('Error fetching categories: $e', name: 'GroupDatabase');
      return [];
    }
  }

  Future<group_models.Category?> getCategory(int id) async {
    try {
      final response = await Server.instance.get<Map<String, dynamic>>(
        '/api/categories/$id/',
        base: BaseUrl.server,
      );

      if (response.ok && response.data != null) {
        return group_models.Category.fromJson(response.data!);
      }

      dev.log(
        'Failed to fetch category: ${response.message}',
        name: 'GroupDatabase',
      );
      return null;
    } catch (e) {
      dev.log('Error fetching category: $e', name: 'GroupDatabase');
      return null;
    }
  }

  Future<List<group_models.Group>> getGroups({
    bool? userGroupsOnly,
    group_models.GroupType? type,
    List<int>? categoryIds,
  }) async {
    try {
      final headers = await _getHeaders();
      final queryParams = <String, String>{};

      if (userGroupsOnly == true) {
        queryParams['user_groups'] = 'true';
      }

      if (type != null) {
        queryParams['type'] = type.toJson();
      }

      final uri = Uri.parse('/api/groups/').replace(
        queryParameters: {
          ...queryParams,
          if (categoryIds != null)
            'category': categoryIds.map((id) => id.toString()).toList(),
        },
      );

      final response = await Server.instance.get<List<dynamic>>(
        uri.toString(),
        headers: headers,
        base: BaseUrl.server,
      );

      if (response.ok && response.data != null) {
        return response.data!
            .map((json) => group_models.Group.fromJson(json))
            .toList();
      }

      dev.log(
        'Failed to fetch groups: ${response.message}',
        name: 'GroupDatabase',
      );
      return [];
    } catch (e) {
      dev.log('Error fetching groups: $e', name: 'GroupDatabase');
      return [];
    }
  }

  Future<group_models.Group?> getGroup(int id) async {
    try {
      final headers = await _getHeaders();

      final response = await Server.instance.get<Map<String, dynamic>>(
        '/api/groups/$id/',
        headers: headers,
        base: BaseUrl.server,
      );

      if (response.ok && response.data != null) {
        return group_models.Group.fromJson(response.data!);
      }

      dev.log(
        'Failed to fetch group: ${response.message}',
        name: 'GroupDatabase',
      );
      return null;
    } catch (e) {
      dev.log('Error fetching group: $e', name: 'GroupDatabase');
      return null;
    }
  }

  Future<List<group_models.Group>> getOwnedGroups() async {
    try {
      final headers = await _getHeaders();
      final response = await Server.instance.get<List<dynamic>>(
        '/api/users/me/groups/owned',
        headers: headers,
        base: BaseUrl.server,
      );

      if (response.ok && response.data != null) {
        dev.log(
          'Fetched owned groups: ${response.data.toString()}',
          name: 'GroupDatabase:getOwnedGroups',
        );
        return response.data!
            .map((json) => group_models.Group.fromJson(json))
            .toList();
      }
      dev.log(
        'Failed to fetch owned groups: ${response.message}',
        name: 'GroupDatabase:getOwnedGroups',
      );
      return [];
    } catch (e) {
      dev.log(
        'Error fetching owned groups: $e',
        name: 'GroupDatabase:getOwnedGroups',
      );
      return [];
    }
  }

  Future<List<group_models.Group>> getJoinedGroups() async {
    try {
      final headers = await _getHeaders();
      final response = await Server.instance.get<List<dynamic>>(
        '/api/users/me/groups/joined',
        headers: headers,
        base: BaseUrl.server,
      );

      if (response.ok && response.data != null) {
        dev.log(
          'Fetched joined groups: ${response.data.toString()}',
          name: 'GroupDatabase:getJoinedGroups',
        );
        return response.data!
            .map((json) => group_models.Group.fromJson(json))
            .toList();
      }
      dev.log(
        'Failed to fetch joined groups: ${response.message}',
        name: 'GroupDatabase:getJoinedGroups',
      );
      return [];
    } catch (e) {
      dev.log(
        'Error fetching joined groups: $e',
        name: 'GroupDatabase:getJoinedGroups',
      );
      return [];
    }
  }

  Future<List<group_models.Group>> getSuggestedGroups() async {
    try {
      final headers = await _getHeaders();
      final response = await Server.instance.get<List<dynamic>>(
        '/api/users/me/groups/suggested',
        headers: headers,
        base: BaseUrl.server,
      );

      if (response.ok && response.data != null) {
        dev.log(
          'Fetched suggested groups: ${response.data.toString()}',
          name: 'GroupDatabase:getSuggestedGroups',
        );
        return response.data!
            .map((json) => group_models.Group.fromJson(json))
            .toList();
      }
      dev.log(
        'Failed to fetch suggested groups: ${response.message}',
        name: 'GroupDatabase:getSuggestedGroups',
      );
      return [];
    } catch (e) {
      dev.log(
        'Error fetching suggested groups: $e',
        name: 'GroupDatabase:getSuggestedGroups',
      );
      return [];
    }
  }

  Future<group_models.Group?> createGroup({
    required String name,
    required group_models.GroupType type,
    required List<group_models.Category> categories,
    required int memberLimit,
    int? moodleGroupingId,
  }) async {
    try {
      final headers = await _getHeaders();

      final body = {
        'name': name,
        'type': type.toJson(),
        'category_ids': categories.map((c) => c.id).toList(),
        'member_limit': memberLimit,
        if (moodleGroupingId != null) 'moodle_grouping_id': moodleGroupingId,
      };

      final response = await Server.instance.post<Map<String, dynamic>>(
        '/api/groups/',
        body,
        headers: headers,
        base: BaseUrl.server,
      );

      if (response.ok && response.data != null) {
        return group_models.Group.fromJson(response.data!);
      }

      dev.log(
        'Failed to create group: ${response.message}',
        name: 'GroupDatabase',
      );
      return null;
    } catch (e) {
      dev.log('Error creating group: $e', name: 'GroupDatabase');
      return null;
    }
  }

  Future<group_models.Group?> updateGroup({
    required int groupId,
    String? name,
    group_models.GroupType? type,
    List<group_models.Category>? categories,
    int? memberLimit,
    int? moodleGroupingId,
  }) async {
    try {
      final headers = await _getHeaders();

      final body = <String, dynamic>{};
      if (name != null) body['name'] = name;
      if (type != null) body['type'] = type.toJson();
      if (categories != null) {
        body['category_ids'] = categories.map((c) => c.id).toList();
      }
      if (memberLimit != null) body['member_limit'] = memberLimit;
      if (moodleGroupingId != null) {
        body['moodle_grouping_id'] = moodleGroupingId;
      }

      final response = await Server.instance.patch<Map<String, dynamic>>(
        '/api/groups/$groupId/',
        body,
        headers: headers,
        base: BaseUrl.server,
      );

      if (response.ok && response.data != null) {
        return group_models.Group.fromJson(response.data!);
      }

      dev.log(
        'Failed to update group: ${response.message}',
        name: 'GroupDatabase',
      );
      return null;
    } catch (e) {
      dev.log('Error updating group: $e', name: 'GroupDatabase');
      return null;
    }
  }

  Future<bool> deleteGroup(int groupId) async {
    try {
      final headers = await _getHeaders();

      final response = await Server.instance.delete(
        '/api/groups/$groupId/',
        headers: headers,
        base: BaseUrl.server,
      );

      if (response.ok) {
        return true;
      }

      dev.log(
        'Failed to delete group: ${response.message}',
        name: 'GroupDatabase',
      );
      return false;
    } catch (e) {
      dev.log('Error deleting group: $e', name: 'GroupDatabase');
      return false;
    }
  }

  Future<group_models.GroupChat?> getGroupChat(int groupId) async {
    try {
      final headers = await _getHeaders();

      final response = await Server.instance.get<Map<String, dynamic>>(
        '/api/groups/$groupId/chat/',
        headers: headers,
        base: BaseUrl.server,
      );

      if (response.ok && response.data != null) {
        return group_models.GroupChat.fromJson(response.data!);
      }

      dev.log(
        'Failed to fetch group chat: ${response.message}',
        name: 'GroupDatabase',
      );
      return null;
    } catch (e) {
      dev.log('Error fetching group chat: $e', name: 'GroupDatabase');
      return null;
    }
  }

  Future<bool> joinGroup(int groupId) async {
    try {
      final headers = await _getHeaders();

      final response = await Server.instance.post(
        '/api/groups/$groupId/join/',
        {},
        headers: headers,
        base: BaseUrl.server,
      );

      if (response.ok) {
        return true;
      }

      dev.log(
        'Failed to join group: ${response.message}',
        name: 'GroupDatabase',
      );
      return false;
    } catch (e) {
      dev.log('Error joining group: $e', name: 'GroupDatabase');
      return false;
    }
  }

  Future<bool> leaveGroup(int groupId) async {
    try {
      final headers = await _getHeaders();

      final response = await Server.instance.post(
        '/api/groups/$groupId/leave/',
        {},
        headers: headers,
        base: BaseUrl.server,
      );

      if (response.ok) {
        return true;
      }

      dev.log(
        'Failed to leave group: ${response.message}',
        name: 'GroupDatabase',
      );
      return false;
    } catch (e) {
      dev.log('Error leaving group: $e', name: 'GroupDatabase');
      return false;
    }
  }

  Future<bool> addMemberToGroup({
    required int groupId,
    required String userId,
  }) async {
    try {
      final headers = await _getHeaders();

      final response = await Server.instance.post(
        '/api/groups/$groupId/add_member/',
        {'user_id': userId},
        headers: headers,
        base: BaseUrl.server,
      );

      if (response.ok) {
        return true;
      }

      dev.log(
        'Failed to add member: ${response.message}',
        name: 'GroupDatabase',
      );
      return false;
    } catch (e) {
      dev.log('Error adding member: $e', name: 'GroupDatabase');
      return false;
    }
  }

  Future<bool> removeMemberFromGroup({
    required int groupId,
    required String userId,
  }) async {
    try {
      final headers = await _getHeaders();

      final response = await Server.instance.post(
        '/api/groups/$groupId/remove_member/',
        {'user_id': userId},
        headers: headers,
        base: BaseUrl.server,
      );

      if (response.ok) {
        return true;
      }

      dev.log(
        'Failed to remove member: ${response.message}',
        name: 'GroupDatabase',
      );
      return false;
    } catch (e) {
      dev.log('Error removing member: $e', name: 'GroupDatabase');
      return false;
    }
  }

  Future<bool> transferLeadership({
    required int groupId,
    required String newLeaderId,
  }) async {
    try {
      final headers = await _getHeaders();

      final response = await Server.instance.post(
        '/api/groups/$groupId/transfer_leadership/',
        {'user_id': newLeaderId},
        headers: headers,
        base: BaseUrl.server,
      );

      if (response.ok) {
        return true;
      }

      dev.log(
        'Failed to transfer leadership: ${response.message}',
        name: 'GroupDatabase',
      );
      return false;
    } catch (e) {
      dev.log('Error transferring leadership: $e', name: 'GroupDatabase');
      return false;
    }
  }

  Future<List<group_models.Message>> getMessages(int chatId) async {
    try {
      final headers = await _getHeaders();

      final response = await Server.instance.get<List<dynamic>>(
        '/api/messages/?chat=$chatId',
        headers: headers,
        base: BaseUrl.server,
      );

      if (response.ok && response.data != null) {
        return response.data!
            .map((json) => group_models.Message.fromJson(json))
            .toList();
      }

      dev.log(
        'Failed to fetch messages: ${response.message}',
        name: 'GroupDatabase',
      );
      return [];
    } catch (e) {
      dev.log('Error fetching messages: $e', name: 'GroupDatabase');
      return [];
    }
  }

  Future<group_models.Message?> sendMessage({
    required int chatId,
    required String content,
  }) async {
    try {
      final headers = await _getHeaders();

      final body = {'chat': chatId, 'content': content};

      final response = await Server.instance.post<Map<String, dynamic>>(
        '/api/messages/',
        body,
        headers: headers,
        base: BaseUrl.server,
      );

      if (response.ok && response.data != null) {
        return group_models.Message.fromJson(response.data!);
      }

      dev.log(
        'Failed to send message: ${response.message}',
        name: 'GroupDatabase',
      );
      return null;
    } catch (e) {
      dev.log('Error sending message: $e', name: 'GroupDatabase');
      return null;
    }
  }
}

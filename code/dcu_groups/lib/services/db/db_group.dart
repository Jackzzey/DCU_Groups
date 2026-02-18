import 'dart:developer' as dev;
import 'package:dcu_groups/services/db/models/models.dart' as group_models;
import 'package:dcu_groups/services/server/server.dart';
import 'package:dcu_groups/services/auth/auth.dart';

class GroupDatabaseService {
  final Server server;
  final AuthService auth;

  GroupDatabaseService({required this.server, required this.auth});

  Future<T?> _wrap<T>(
    Future<T?> Function() fn, {
    required String logLabel,
  }) async {
    try {
      return await fn();
    } catch (e) {
      dev.log(
        'GroupDatabase error during $logLabel: $e',
        name: 'GroupDatabase',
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

  Future<List<group_models.Category>> getCategories() async {
    final result = await _wrap(() async {
      final response = await server.get<List<dynamic>>(
        '/api/categories/',
        headers: await _getHeaders(),
        base: BaseUrl.server,
      );
      final data = response.data;
      if (response.ok && data != null) {
        return data.map((j) => group_models.Category.fromJson(j)).toList();
      }
      return null;
    }, logLabel: 'getCategories');
    return result ?? [];
  }

  Future<group_models.Category?> getCategory(int id) async {
    return await _wrap(() async {
      final response = await server.get<Map<String, dynamic>>(
        '/api/categories/$id/',
        headers: await _getHeaders(),
        base: BaseUrl.server,
      );
      final data = response.data;
      return (response.ok && data != null)
          ? group_models.Category.fromJson(data)
          : null;
    }, logLabel: 'getCategory');
  }

  Future<List<group_models.Group>> getGroups({
    bool? userGroupsOnly,
    group_models.GroupType? type,
    List<int>? categoryIds,
  }) async {
    final result = await _wrap(() async {
      final queryParams = {
        if (userGroupsOnly == true) 'user_groups': 'true',
        if (type != null) 'type': type.toJson(),
        if (categoryIds != null)
          'category': categoryIds.map((id) => id.toString()).toList(),
      };
      final uri = Uri(
        path: '/api/groups/',
        queryParameters: queryParams,
      ).toString();
      final response = await server.get<List<dynamic>>(
        uri,
        headers: await _getHeaders(),
        base: BaseUrl.server,
      );
      final data = response.data;
      if (response.ok && data != null) {
        return data.map((j) => group_models.Group.fromJson(j)).toList();
      }
      return null;
    }, logLabel: 'getGroups');
    return result ?? [];
  }

  Future<group_models.Group?> getGroup(int id) async {
    return await _wrap(() async {
      final response = await server.get<Map<String, dynamic>>(
        '/api/groups/$id/',
        headers: await _getHeaders(),
        base: BaseUrl.server,
      );
      final data = response.data;
      return (response.ok && data != null)
          ? group_models.Group.fromJson(data)
          : null;
    }, logLabel: 'getGroup');
  }

  Future<List<group_models.Group>> getOwnedGroups() =>
      _getGroupsByPath('/api/users/me/groups/owned/', 'getOwnedGroups');

  Future<List<group_models.Group>> getJoinedGroups() =>
      _getGroupsByPath('/api/users/me/groups/joined/', 'getJoinedGroups');

  Future<List<group_models.Group>> getSuggestedGroups() =>
      _getGroupsByPath('/api/users/me/groups/suggested/', 'getSuggestedGroups');

  Future<List<group_models.Group>> discoverGroups({
    String? search,
    List<int>? categoryIds,
<<<<<<< HEAD
=======
    group_models.GroupType? groupType,
>>>>>>> e32441277066619e15fd160499c3c8f389b56f3e
  }) async {
    final result = await _wrap(() async {
      final queryParams = <String, String>{};

      if (search != null && search.isNotEmpty) {
        queryParams['search'] = search;
      }

      if (categoryIds != null && categoryIds.isNotEmpty) {
        queryParams['categories'] = categoryIds.join(',');
      }

<<<<<<< HEAD
=======
      if (groupType != null) {
        queryParams['type'] = groupType.toJson();
      }

>>>>>>> e32441277066619e15fd160499c3c8f389b56f3e
      final uri = Uri(
        path: '/api/groups/discover/',
        queryParameters: queryParams.isEmpty ? null : queryParams,
      ).toString();

      final response = await server.get<List<dynamic>>(
        uri,
        headers: await _getHeaders(),
        base: BaseUrl.server,
      );

      final data = response.data;
      if (response.ok && data != null) {
        return data.map((j) => group_models.Group.fromJson(j)).toList();
      }
      return null;
    }, logLabel: 'discoverGroups');
    return result ?? [];
  }

  Future<List<group_models.Group>> _getGroupsByPath(
    String path,
    String label,
  ) async {
    final result = await _wrap(() async {
      final response = await server.get<List<dynamic>>(
        path,
        headers: await _getHeaders(),
        base: BaseUrl.server,
      );
      final data = response.data;
      if (response.ok && data != null) {
        return data.map((j) => group_models.Group.fromJson(j)).toList();
      }
      return null;
    }, logLabel: label);
    return result ?? [];
  }

  Future<group_models.Group?> createGroup({
    required String name,
    required group_models.GroupType type,
    required List<group_models.Category> categories,
    required int memberLimit,
    int? moodleGroupingId,
  }) async {
    return await _wrap(() async {
      final body = {
        'name': name,
        'type': type.toJson(),
        'category_ids': categories.map((c) => c.id).toList(),
        'member_limit': memberLimit,
        'moodle_grouping_id': ?moodleGroupingId,
      };
      final response = await server.post<Map<String, dynamic>>(
        '/api/groups/',
        body,
        headers: await _getHeaders(),
        base: BaseUrl.server,
      );
      final data = response.data;
      return (response.ok && data != null)
          ? group_models.Group.fromJson(data)
          : null;
    }, logLabel: 'createGroup');
  }

  Future<group_models.Group?> updateGroup({
    required int groupId,
    String? name,
    group_models.GroupType? type,
    List<group_models.Category>? categories,
    int? memberLimit,
    int? moodleGroupingId,
  }) async {
    return await _wrap(() async {
      final body = {
        'name': ?name,
        if (type != null) 'type': type.toJson(),
        if (categories != null)
          'category_ids': categories.map((c) => c.id).toList(),
        'member_limit': ?memberLimit,
        'moodle_grouping_id': ?moodleGroupingId,
      };
      final response = await server.patch<Map<String, dynamic>>(
        '/api/groups/$groupId/',
        body,
        headers: await _getHeaders(),
        base: BaseUrl.server,
      );
      final data = response.data;
      return (response.ok && data != null)
          ? group_models.Group.fromJson(data)
          : null;
    }, logLabel: 'updateGroup');
  }

  Future<bool> deleteGroup(int groupId) async {
    final response = await server.delete<dynamic>(
      '/api/groups/$groupId/',
      headers: await _getHeaders(),
      base: BaseUrl.server,
    );
    return response.ok;
  }

  Future<bool> leaveGroup(int groupId) async {
    final response = await server.post<dynamic>(
      '/api/groups/$groupId/leave_group/',
      {},
      headers: await _getHeaders(),
      base: BaseUrl.server,
    );
    return response.ok;
  }

  Future<bool> addMemberToGroup({
    required int groupId,
    required String userId,
  }) async {
    final response = await server.post<dynamic>(
      '/api/groups/$groupId/add_member/',
      {'user_id': userId},
      headers: await _getHeaders(),
      base: BaseUrl.server,
    );
    return response.ok;
  }

  Future<bool> removeMemberFromGroup({
    required int groupId,
    required String userId,
  }) async {
    final response = await server.post<dynamic>(
      '/api/groups/$groupId/remove_member/',
      {'user_id': userId},
      headers: await _getHeaders(),
      base: BaseUrl.server,
    );
    return response.ok;
  }

  Future<bool> transferLeadership({
    required int groupId,
    required String newLeaderId,
  }) async {
    final response = await server.post<dynamic>(
      '/api/groups/$groupId/transfer_leadership/',
      {'user_id': newLeaderId},
      headers: await _getHeaders(),
      base: BaseUrl.server,
    );
    return response.ok;
  }
}

class GroupDatabase {
  GroupDatabase._();

  static final GroupDatabaseService _service = GroupDatabaseService(
    server: Server.instance,
    auth: Auth.instance,
  );

  static GroupDatabaseService get instance => _service;

  static Future<List<group_models.Category>> getCategories() =>
      _service.getCategories();

  static Future<group_models.Category?> getCategory(int id) =>
      _service.getCategory(id);

  static Future<List<group_models.Group>> getGroups({
    bool? userGroupsOnly,
    group_models.GroupType? type,
    List<int>? categoryIds,
  }) => _service.getGroups(
    userGroupsOnly: userGroupsOnly,
    type: type,
    categoryIds: categoryIds,
  );

  static Future<group_models.Group?> getGroup(int id) => _service.getGroup(id);

  static Future<List<group_models.Group>> getOwnedGroups() =>
      _service.getOwnedGroups();

  static Future<List<group_models.Group>> getJoinedGroups() =>
      _service.getJoinedGroups();

  static Future<List<group_models.Group>> getSuggestedGroups() =>
      _service.getSuggestedGroups();

  static Future<List<group_models.Group>> discoverGroups({
    String? search,
    List<int>? categoryIds,
<<<<<<< HEAD
  }) => _service.discoverGroups(
    search: search,
    categoryIds: categoryIds,
=======
    group_models.GroupType? groupType,
  }) => _service.discoverGroups(
    search: search,
    categoryIds: categoryIds,
    groupType: groupType,
>>>>>>> e32441277066619e15fd160499c3c8f389b56f3e
  );

  static Future<group_models.Group?> createGroup({
    required String name,
    required group_models.GroupType type,
    required List<group_models.Category> categories,
    required int memberLimit,
    int? moodleGroupingId,
  }) => _service.createGroup(
    name: name,
    type: type,
    categories: categories,
    memberLimit: memberLimit,
    moodleGroupingId: moodleGroupingId,
  );

  static Future<group_models.Group?> updateGroup({
    required int groupId,
    String? name,
    group_models.GroupType? type,
    List<group_models.Category>? categories,
    int? memberLimit,
    int? moodleGroupingId,
  }) => _service.updateGroup(
    groupId: groupId,
    name: name,
    type: type,
    categories: categories,
    memberLimit: memberLimit,
    moodleGroupingId: moodleGroupingId,
  );

  static Future<bool> deleteGroup(int groupId) => _service.deleteGroup(groupId);

  static Future<bool> leaveGroup(int groupId) => _service.leaveGroup(groupId);

  static Future<bool> addMemberToGroup({
    required int groupId,
    required String userId,
  }) => _service.addMemberToGroup(groupId: groupId, userId: userId);

  static Future<bool> removeMemberFromGroup({
    required int groupId,
    required String userId,
  }) => _service.removeMemberFromGroup(groupId: groupId, userId: userId);

  static Future<bool> transferLeadership({
    required int groupId,
    required String newLeaderId,
  }) => _service.transferLeadership(groupId: groupId, newLeaderId: newLeaderId);
}

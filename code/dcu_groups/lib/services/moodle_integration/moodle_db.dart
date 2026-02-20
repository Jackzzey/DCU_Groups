import 'dart:developer' as dev;
import 'package:dcu_groups/services/auth/auth.dart';
import 'package:dcu_groups/services/db/models/models.dart';
import 'package:dcu_groups/services/moodle_integration/moodle_result.dart';
import 'package:dcu_groups/services/server/server.dart';

class MoodleDatabaseService {
  final Server server;
  final AuthService auth;

  MoodleDatabaseService({required this.server, required this.auth});

  Future<MoodleResult<T>> _wrap<T>(
    Future<T> Function() fn, {
    String? name,
  }) async {
    try {
      final data = await fn();
      return MoodleResult<T>(data: data);
    } catch (e) {
      dev.log(
        'Moodle request failed: $e',
        name: name ?? 'MoodleDatabase',
        level: 1000,
      );
      return MoodleResult<T>(error: e.toString());
    }
  }

  Future<Map<String, String>> _getHeaders() async {
    final idToken = await auth.getIdToken();
    return {
      'Content-Type': 'application/json',
      'Authorization': 'Bearer $idToken',
    };
  }

  Future<MoodleResult<Map<String, dynamic>>> getUserCourse({
    required int courseId,
  }) async {
    return _wrap<Map<String, dynamic>>(() async {
      final response = await server.get(
        "/api/users/me/courses/$courseId/",
        headers: await _getHeaders(),
        base: BaseUrl.server,
      );

      final data = response.data;
      if (!response.ok || data == null) {
        throw Exception(response.message ?? 'Failed to fetch course');
      }
      return data;
    }, name: 'MoodleDatabase:getUserCourse');
  }

  Future<MoodleResult<List<Map<String, dynamic>>>> getUserCourses() async {
    return _wrap<List<Map<String, dynamic>>>(() async {
      final response = await server.get(
        "/api/users/me/courses/",
        headers: await _getHeaders(),
        base: BaseUrl.server,
      );

      final data = response.data;
      if (!response.ok || data == null) {
        throw Exception(response.message ?? 'Failed to fetch courses');
      }
      if (data is List) {
        return data.map((item) => item as Map<String, dynamic>).toList();
      }
      if (data is Map<String, dynamic>) {
        return [data];
      }
      throw Exception(
        'Expected list or object but received ${data.runtimeType}',
      );
    }, name: 'MoodleDatabase:getUserCourses');
  }

  Future<MoodleResult<Map<String, dynamic>>> getUserCourseWithAssignments({
    required int courseId,
  }) async {
    return _wrap<Map<String, dynamic>>(() async {
      final response = await server.get(
        "/api/users/me/courses/$courseId/assignments/",
        headers: await _getHeaders(),
        base: BaseUrl.server,
      );
      final data = response.data;
      if (!response.ok || data == null) {
        throw Exception(response.message ?? 'Failed to fetch assignments');
      }
      if (data is! Map<String, dynamic>) {
        throw Exception(
          'Expected course object but received ${data.runtimeType}',
        );
      }
      final rawAssignments = data['assignments'] as List? ?? [];
      data['assignments'] = rawAssignments
          .map((e) => e as Map<String, dynamic>)
          .toList();
      return data;
    }, name: 'MoodleDatabase:getUserCourseWithAssignments');
  }

  Future<MoodleResult<Map<String, dynamic>>> getUserCourseAssignment({
    required int courseId,
    required int assignmentId,
  }) async {
    return _wrap<Map<String, dynamic>>(() async {
      final response = await server.get(
        "/api/users/me/courses/$courseId/assignments/$assignmentId/",
        headers: await _getHeaders(),
        base: BaseUrl.server,
      );
      final data = response.data;
      if (!response.ok || data == null) {
        throw Exception(response.message ?? 'Failed to fetch assignment');
      }
      if (data is List) {
        if (data.isNotEmpty) {
          return data.first as Map<String, dynamic>;
        }
        throw Exception('Assignment not found in list');
      }
      if (data is Map<String, dynamic>) {
        return data;
      }
      throw Exception('Unexpected data format received from server');
    }, name: 'MoodleDatabase:getUserCourseAssignment');
  }

  Future<MoodleResult<List<dynamic>>> getUserActivities() async {
    return _wrap<List<dynamic>>(() async {
      final response = await server.get(
        "/api/users/me/activities/",
        headers: await _getHeaders(),
        base: BaseUrl.server,
      );

      final data = response.data;
      if (!response.ok || data == null) {
        throw Exception(response.message ?? 'Failed to fetch activities');
      }
      if (data is List) return data;
      if (data is Map) return [data];
      return [];
    }, name: 'MoodleDatabase:getUserActivities');
  }

  Future<MoodleResult<List<dynamic>>> getUserCourseActivities() async {
    return _wrap<List<dynamic>>(() async {
      final response = await server.get(
        "/api/users/me/courses/activities/",
        headers: await _getHeaders(),
        base: BaseUrl.server,
      );

      final data = response.data;
      if (!response.ok || data == null) {
        throw Exception(
          response.message ?? 'Failed to fetch course activities',
        );
      }
      if (data is List) return data;
      if (data is Map) return [data];
      return [];
    }, name: 'MoodleDatabase:getUserCourseActivities');
  }

  Future<MoodleResult<Map<String, dynamic>>> isTeacherForCourse(
    int courseId,
  ) async {
    return _wrap<Map<String, dynamic>>(() async {
      final response = await server.get(
        "/api/users/me/courses/$courseId/is_teacher/",
        headers: await _getHeaders(),
        base: BaseUrl.server,
      );
      final data = response.data;
      if (!response.ok || data == null) {
        throw Exception(response.message ?? 'Failed to check teacher status');
      }
      if (data is Map<String, dynamic>) {
        return data;
      }
      throw Exception('Unexpected response format');
    }, name: 'MoodleDatabase:isTeacherForCourse');
  }

  Future<MoodleResult<List<Map<String, dynamic>>>> getAssignmentGroups({
    required int courseId,
    required int assignmentId,
  }) async {
    return _wrap<List<Map<String, dynamic>>>(() async {
      final response = await server.get(
        "/api/users/me/courses/$courseId/assignments/$assignmentId/groups/",
        headers: await _getHeaders(),
        base: BaseUrl.server,
      );
      final data = response.data;
      dev.log('Groups response: ${response.data}');
      if (!response.ok || data == null) {
        throw Exception(response.message ?? "Failed to fetch groups");
      }
      if (response.statusCode == 200) {
        if (data is Map<String, dynamic> && data.containsKey('groups')) {
          return (data['groups'] as List).cast<Map<String, dynamic>>();
        } else if (data is List) {
          return data.cast<Map<String, dynamic>>();
        }
        throw Exception('Unexpected data format from server');
      } else if (response.statusCode == 404) {
        throw Exception('Assignment not found');
      } else if (response.statusCode == 502) {
        throw Exception('Failed to fetch groups from Moodle');
      }
      throw Exception(
        'Unexpected data format received from server (${response.statusCode})',
      );
    }, name: 'MoodleDatabase:getAssignmentGroups');
  }

  Future<MoodleResult<List<Map<String, dynamic>>>> createOrFetchServerGroups({
    required int courseId,
    required int assignmentId,
  }) {
    return _wrap<List<Map<String, dynamic>>>(() async {
      final response = await server.get(
        "/api/groupings/assignment/$assignmentId/?course_id=$courseId",
        headers: await _getHeaders(),
        base: BaseUrl.server,
      );
      final data = response.data;
      dev.log('Groups response: ${response.data}');
      if (!response.ok || data == null) {
        throw Exception(response.message ?? "Failed to fetch groups");
      }

      if (data is Map<String, dynamic> && data.containsKey('groups')) {
        return (data['groups'] as List).cast<Map<String, dynamic>>();
      }

      return [];
    }, name: 'MoodleDatabase:createOrFetchServerGroups');
  }

  Future<MoodleResult<Map<String, dynamic>>> getGroupingSettings({
    required int assignmentId,
    int? courseId,
  }) async {
    return _wrap<Map<String, dynamic>>(() async {
      final path = courseId != null
          ? "/api/groupings/assignment/$assignmentId/?course_id=$courseId"
          : "/api/groupings/assignment/$assignmentId/";
      final response = await server.get(
        path,
        headers: await _getHeaders(),
        base: BaseUrl.server,
      );

      final data = response.data;
      if (!response.ok || data == null) {
        throw Exception(
          response.message ?? 'Failed to fetch grouping settings',
        );
      }

      if (data is Map<String, dynamic>) return data;
      return {};
    }, name: 'MoodleDatabase:getGroupingSettings');
  }

  Future<MoodleResult<Map<String, dynamic>>> saveGroupingSettings({
    required int assignmentId,
    int? groupingId,
    required Map<String, dynamic> settings,
    int? courseId,
  }) async {
    return _wrap<Map<String, dynamic>>(() async {
      final payload = {'assignment_id': assignmentId, 'settings': settings};

      if (groupingId != null) {
        payload['grouping_id'] = groupingId;
      }

      if (courseId != null) {
        payload['course_id'] = courseId;
      }

      final response = await server.post(
        "/api/groupings/settings/",
        payload,
        headers: await _getHeaders(),
        base: BaseUrl.server,
      );

      final data = response.data;
      if (!response.ok || data == null) {
        throw Exception(response.message ?? 'Failed to save grouping settings');
      }

      if (data is Map<String, dynamic>) return data;
      return {};
    }, name: 'MoodleDatabase:saveGroupingSettings');
  }

  Future<MoodleResult<Map<String, dynamic>>> pushGroupingToMoodle({
    required int groupingId,
    required int assignmentId,
    String? groupingName,
    int? courseId,
  }) async {
    return _wrap<Map<String, dynamic>>(() async {
      final payload = <String, dynamic>{'assignment_id': assignmentId};

      if (groupingName != null) {
        payload['grouping_name'] = groupingName;
      }

      if (courseId != null) {
        payload['course_id'] = courseId;
      }

      final response = await server.post(
        "/api/groupings/$groupingId/push-to-moodle/",
        payload,
        headers: await _getHeaders(),
        base: BaseUrl.server,
      );

      final data = response.data;
      if (!response.ok || data == null) {
        throw Exception(
          response.message ?? 'Failed to push grouping to Moodle',
        );
      }

      if (data is Map<String, dynamic>) return data;
      return {};
    }, name: 'MoodleDatabase:pushGroupingToMoodle');
  }

  Future<MoodleResult<Map<String, dynamic>>> getGrouping({
    required int groupingId,
  }) async {
    return _wrap<Map<String, dynamic>>(() async {
      final response = await server.get(
        "/api/groupings/$groupingId/",
        headers: await _getHeaders(),
        base: BaseUrl.server,
      );

      final data = response.data;
      if (!response.ok || data == null) {
        throw Exception(response.message ?? 'Failed to fetch grouping');
      }

      if (data is Map<String, dynamic>) return data;
      return {};
    }, name: 'MoodleDatabase:getGrouping');
  }

  Future<MoodleResult<Map<String, dynamic>>> getGroupingByAssignment({
    required int assignmentId,
    int? courseId,
  }) async {
    return _wrap<Map<String, dynamic>>(() async {
      final path = courseId != null
          ? "/api/groupings/assignment/$assignmentId/?course_id=$courseId"
          : "/api/groupings/assignment/$assignmentId/";
      final response = await server.get(
        path,
        headers: await _getHeaders(),
        base: BaseUrl.server,
      );

      final data = response.data;
      if (!response.ok || data == null) {
        throw Exception(
          response.message ?? 'Failed to fetch grouping for assignment',
        );
      }

      if (data is Map<String, dynamic>) return data;
      return {};
    }, name: 'MoodleDatabase:getGroupingByAssignment');
  }

  Future<MoodleResult<List<Map<String, dynamic>>>> getGroupingGroups({
    required int groupingId,
  }) async {
    return _wrap<List<Map<String, dynamic>>>(() async {
      final response = await server.get(
        "/api/groupings/$groupingId/groups/",
        headers: await _getHeaders(),
        base: BaseUrl.server,
      );

      final data = response.data;
      if (!response.ok || data == null) {
        throw Exception(response.message ?? 'Failed to fetch grouping groups');
      }

      if (data is Map<String, dynamic> && data.containsKey('groups')) {
        return (data['groups'] as List).cast<Map<String, dynamic>>();
      } else if (data is List) {
        return data.cast<Map<String, dynamic>>();
      }
      return [];
    }, name: 'MoodleDatabase:getGroupingGroups');
  }

  Future<MoodleResult<bool>> addGroupToGrouping({
    required int groupingId,
    required int groupId,
  }) async {
    return _wrap<bool>(() async {
      final response = await server.post(
        "/api/groupings/$groupingId/add-group/",
        {'group_id': groupId},
        headers: await _getHeaders(),
        base: BaseUrl.server,
      );

      return response.ok;
    }, name: 'MoodleDatabase:addGroupToGrouping');
  }

  Future<MoodleResult<Map<String, dynamic>>> autoAssignUserToGroup({
    required int groupingId,
    String? userId,
    bool forceReassign = false,
  }) async {
    return _wrap<Map<String, dynamic>>(() async {
      final Map<String, dynamic> payload = {'force_reassign': forceReassign};

      if (userId != null) {
        payload['user_id'] = userId;
      }

      final response = await server.post(
        "/api/groupings/$groupingId/auto-assign/",
        payload,
        headers: await _getHeaders(),
        base: BaseUrl.server,
      );

      final data = response.data;
      if (!response.ok || data == null) {
        throw Exception(response.message ?? 'Failed to auto-assign to group');
      }

      if (data is Map<String, dynamic>) return data;
      return {};
    }, name: 'MoodleDatabase:autoAssignUserToGroup');
  }

  Future<MoodleResult<Map<String, dynamic>>> randomAssignUserToGroup({
    required int groupingId,
    String? userId,
    bool forceReassign = false,
  }) async {
    return _wrap<Map<String, dynamic>>(() async {
      final Map<String, dynamic> payload = {'force_reassign': forceReassign};

      if (userId != null) {
        payload['user_id'] = userId;
      }

      final response = await server.post(
        "/api/groupings/$groupingId/random-assign/",
        payload,
        headers: await _getHeaders(),
        base: BaseUrl.server,
      );

      final data = response.data;
      if (!response.ok || data == null) {
        throw Exception(response.message ?? 'Failed to random-assign to group');
      }

      if (data is Map<String, dynamic>) return data;
      return {};
    }, name: 'MoodleDatabase:randomAssignUserToGroup');
  }

  Future<MoodleResult<bool>> removeGroupFromGrouping({
    required int groupingId,
    required int groupId,
  }) async {
    return _wrap<bool>(() async {
      final response = await server.post(
        "/api/groupings/$groupingId/remove-group/",
        {'group_id': groupId},
        headers: await _getHeaders(),
        base: BaseUrl.server,
      );

      return response.ok;
    }, name: 'MoodleDatabase:removeGroupFromGrouping');
  }

  Future<MoodleResult<Map<String, dynamic>>> forceGroupAll({
    required int groupingId,
    int? courseId,
    String algorithm = 'simple',
  }) async {
    return _wrap<Map<String, dynamic>>(() async {
      final payload = <String, dynamic>{'algorithm': algorithm};
      if (courseId != null) {
        payload['course_id'] = courseId;
      }

      final response = await server.post(
        "/api/groupings/$groupingId/force-group-all/",
        payload,
        headers: await _getHeaders(),
        base: BaseUrl.server,
      );

      final data = response.data;
      if (!response.ok || data == null) {
        throw Exception(response.message ?? 'Failed to force group all users');
      }

      if (data is Map<String, dynamic>) return data;
      return {};
    }, name: 'MoodleDatabase:forceGroupAll');
  }
}

class MoodleDatabase {
  MoodleDatabase._();

  static final MoodleDatabaseService _instance = MoodleDatabaseService(
    server: Server.instance,
    auth: Auth.instance,
  );

  static MoodleDatabaseService get instance => _instance;

  static Future<MoodleResult<Map<String, dynamic>>> getUserCourse({
    required int courseId,
  }) async {
    return _instance.getUserCourse(courseId: courseId);
  }

  static Future<MoodleResult<List<Map<String, dynamic>>>>
  getUserCourses() async {
    return _instance.getUserCourses();
  }

  static Future<MoodleResult<Map<String, dynamic>>>
  getUserCourseWithAssignments({required int courseId}) async {
    return _instance.getUserCourseWithAssignments(courseId: courseId);
  }

  static Future<MoodleResult<Map<String, dynamic>>> getUserCourseAssignment({
    required int courseId,
    required int assignmentId,
  }) async {
    return _instance.getUserCourseAssignment(
      courseId: courseId,
      assignmentId: assignmentId,
    );
  }

  static Future<MoodleResult<List<dynamic>>> getUserActivities() async {
    return _instance.getUserActivities();
  }

  static Future<MoodleResult<List<dynamic>>> getUserCourseActivities() async {
    return _instance.getUserCourseActivities();
  }

  static Future<MoodleResult<Map<String, dynamic>>> isTeacherForCourse(
    int courseId,
  ) async {
    return _instance.isTeacherForCourse(courseId);
  }

  static Future<MoodleResult<List<Map<String, dynamic>>>> getAssignmentGroups({
    required int courseId,
    required int assignmentId,
  }) async {
    return _instance.getAssignmentGroups(
      courseId: courseId,
      assignmentId: assignmentId,
    );
  }

  static Future<MoodleResult<List<Map<String, dynamic>>>>
  createOrFetchServerGroups({
    required int courseId,
    required int assignmentId,
  }) {
    return _instance.createOrFetchServerGroups(
      courseId: courseId,
      assignmentId: assignmentId,
    );
  }

  static Future<MoodleResult<Map<String, dynamic>>> getGroupingSettings({
    required int assignmentId,
    int? courseId,
  }) async {
    return _instance.getGroupingSettings(
      assignmentId: assignmentId,
      courseId: courseId,
    );
  }

  static Future<MoodleResult<Map<String, dynamic>>> saveGroupingSettings({
    required int assignmentId,
    int? groupingId,
    required Map<String, dynamic> settings,
    int? courseId,
  }) async {
    return _instance.saveGroupingSettings(
      assignmentId: assignmentId,
      groupingId: groupingId,
      settings: settings,
      courseId: courseId,
    );
  }

  static Future<MoodleResult<Map<String, dynamic>>> pushGroupingToMoodle({
    required int groupingId,
    required int assignmentId,
    String? groupingName,
    int? courseId,
  }) async {
    return _instance.pushGroupingToMoodle(
      groupingId: groupingId,
      assignmentId: assignmentId,
      groupingName: groupingName,
      courseId: courseId,
    );
  }

  static Future<MoodleResult<Map<String, dynamic>>> getGrouping({
    required int groupingId,
  }) async {
    return _instance.getGrouping(groupingId: groupingId);
  }

  static Future<MoodleResult<Map<String, dynamic>>> getGroupingByAssignment({
    required int assignmentId,
    int? courseId,
  }) async {
    return _instance.getGroupingByAssignment(
      assignmentId: assignmentId,
      courseId: courseId,
    );
  }

  static Future<MoodleResult<List<Map<String, dynamic>>>> getGroupingGroups({
    required int groupingId,
  }) async {
    return _instance.getGroupingGroups(groupingId: groupingId);
  }

  static Future<MoodleResult<Map<String, dynamic>>> autoAssignUserToGroup({
    required int groupingId,
    String? userId,
    bool forceReassign = true,
  }) async {
    return _instance.autoAssignUserToGroup(
      groupingId: groupingId,
      userId: userId,
      forceReassign: forceReassign,
    );
  }

  static Future<MoodleResult<Map<String, dynamic>>>
  autoAssignUserToGroupWithAlg({
    required int groupingId,
    String? userId,
    bool forceReassign = true,
    required GroupingAlgorithm algorithm,
  }) async {
    switch (algorithm) {
      case GroupingAlgorithm.random:
        return _instance.randomAssignUserToGroup(
          groupingId: groupingId,
          userId: userId,
          forceReassign: forceReassign,
        );
      default:
        return _instance.autoAssignUserToGroup(
          groupingId: groupingId,
          userId: userId,
          forceReassign: forceReassign,
        );
    }
  }

  static Future<MoodleResult<Map<String, dynamic>>> randomAssignUserToGroup({
    required int groupingId,
    String? userId,
    bool forceReassign = true,
  }) async {
    return _instance.autoAssignUserToGroup(
      groupingId: groupingId,
      userId: userId,
      forceReassign: forceReassign,
    );
  }

  static Future<MoodleResult<bool>> addGroupToGrouping({
    required int groupingId,
    required int groupId,
  }) async {
    return _instance.addGroupToGrouping(
      groupingId: groupingId,
      groupId: groupId,
    );
  }

  static Future<MoodleResult<bool>> removeGroupFromGrouping({
    required int groupingId,
    required int groupId,
  }) async {
    return _instance.removeGroupFromGrouping(
      groupingId: groupingId,
      groupId: groupId,
    );
  }

  static Future<MoodleResult<Map<String, dynamic>>> forceGroupAll({
    required int groupingId,
    int? courseId,
    String algorithm = 'simple',
  }) async {
    return _instance.forceGroupAll(
      groupingId: groupingId,
      courseId: courseId,
      algorithm: algorithm,
    );
  }
}

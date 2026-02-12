import 'dart:developer' as dev;
import 'package:dcu_groups/services/auth/auth.dart';
import 'package:dcu_groups/services/moodle_integration/moodle_result.dart';
import 'package:dcu_groups/services/server/server.dart';

class MoodleService {
  final Server server;
  final AuthService auth;

  MoodleService({required this.server, required this.auth});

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
        name: name ?? 'MoodleIntegration',
        level: 1000,
      );
      return MoodleResult<T>(error: e.toString());
    }
  }

  Future<MoodleResult<Map<String, dynamic>>> verifyTicket(String ticket) async {
    return _wrap<Map<String, dynamic>>(() async {
      final response = await server.get(
        '/local/redirector/api.php?ticket=$ticket',
        base: BaseUrl.moodle,
      );
      if (response.ok && response.data is Map<String, dynamic>) {
        dev.log(
          'Ticket verified. Session established.',
          name: 'MoodleIntegration',
        );
        return response.data as Map<String, dynamic>;
      }
      throw Exception(response.message ?? 'Invalid ticket response');
    }, name: 'MoodleIntegration:verifyTicket');
  }

  Future<MoodleResult<void>> syncUserWithMoodle(
    Map<String, dynamic> moodleData,
  ) async {
    return _wrap<void>(() async {
      final serverUser = auth.user;
      if (serverUser == null) {
        dev.log('Aborting: auth.user is null', name: 'MoodleSync');
        return;
      }

      final user = await auth.fetchServerUser(serverUser);
      if (user == null) {
        dev.log('Aborting: fetchServerUser returned null', name: 'MoodleSync');
        return;
      }

      final moodleIdDynamic = moodleData["user"]?["id"];
      dev.log(
        'Raw moodleId from data: $moodleIdDynamic (Type: ${moodleIdDynamic.runtimeType})',
        name: 'MoodleSync',
      );

      int? moodleId;
      if (moodleIdDynamic != null) {
        if (moodleIdDynamic is int) {
          moodleId = moodleIdDynamic;
        } else if (moodleIdDynamic is num) {
          moodleId = moodleIdDynamic.toInt();
        } else {
          moodleId = int.tryParse(moodleIdDynamic.toString());
        }
      }

      if (moodleId == null) {
        dev.log(
          'Aborting: Could not parse a valid moodleId from $moodleIdDynamic',
          name: 'MoodleSync',
        );
        return;
      }

      dev.log(
        'Updating user.academic with moodleId: $moodleId',
        name: 'MoodleSync',
      );
      user.academic = user.academic.copyWith(moodleId: moodleId);

      final idToken = await auth.getIdToken();

      dev.log(
        'Sending PATCH to /api/users/me/ with body: ${user.toJson()}',
        name: 'MoodleSync',
      );

      final response = await server.patch(
        "/api/users/me/",
        user.toJson(),
        headers: {
          'Content-Type': 'application/json',
          'Authorization': 'Bearer $idToken',
        },
        base: BaseUrl.server,
      );

      if (!response.ok) {
        dev.log(
          'PATCH failed. Status: ${response.statusCode}, Message: ${response.message}',
          name: 'MoodleSync',
        );
        throw Exception(response.message ?? 'Failed to patch user');
      }

      dev.log('Sync successful. Updating local notifier.', name: 'MoodleSync');
      auth.serverUserNotifier.update(academic: user.academic);
    }, name: 'MoodleIntegration:syncUserWithMoodle');
  }

  Future<MoodleResult<Map<String, dynamic>>> getUserCourse({
    required int courseId,
  }) async {
    return _wrap<Map<String, dynamic>>(() async {
      final idToken = await auth.getIdToken();
      final response = await server.get(
        "/api/users/me/courses/$courseId",
        headers: {
          'Content-Type': 'application/json',
          'Authorization': 'Bearer $idToken',
        },
        base: BaseUrl.server,
      );

      final data = response.data;
      if (!response.ok || data == null) {
        throw Exception(response.message ?? 'Failed to fetch course');
      }
      return data;
    }, name: 'MoodleIntegration:getUserCourse');
  }

  Future<MoodleResult<List<Map<String, dynamic>>>> getUserCourses() async {
    return _wrap<List<Map<String, dynamic>>>(() async {
      final idToken = await auth.getIdToken();
      final response = await server.get(
        "/api/users/me/courses/",
        headers: {
          'Content-Type': 'application/json',
          'Authorization': 'Bearer $idToken',
        },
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
    }, name: 'MoodleIntegration:getUserCourses');
  }

  Future<MoodleResult<Map<String, dynamic>>> getUserCourseWithAssignments({
    required int courseId,
  }) async {
    return _wrap<Map<String, dynamic>>(() async {
      final idToken = await auth.getIdToken();
      final response = await server.get(
        "/api/users/me/courses/$courseId/assignments",
        headers: {
          'Content-Type': 'application/json',
          'Authorization': 'Bearer $idToken',
        },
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
    }, name: 'MoodleIntegration:getUserCourseWithAssignments');
  }

  Future<MoodleResult<Map<String, dynamic>>> getUserCourseAssignment({
    required int courseId,
    required int assignmentId,
  }) async {
    return _wrap<Map<String, dynamic>>(() async {
      final idToken = await auth.getIdToken();
      final response = await server.get(
        "/api/users/me/courses/$courseId/assignments/$assignmentId",
        headers: {
          'Content-Type': 'application/json',
          'Authorization': 'Bearer $idToken',
        },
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
    }, name: 'MoodleIntegration:getUserCourseAssignment');
  }

  Future<MoodleResult<List<Map<String, dynamic>>>> createOrFetchServerGroups({
    required int courseId,
    required int assignmentId,
  }) {
    return _wrap<List<Map<String, dynamic>>>(() async {
      final idToken = await auth.getIdToken();
      final response = await server.get(
        "/api/users/me/courses/$courseId/assignments/$assignmentId/groups/fetch_or_create",
        headers: {
          'Content-Type': 'application/json',
          'Authorization': 'Bearer $idToken',
        },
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
    }, name: 'MoodleIntegration:createOrFetchServerGroups');
  }

  Future<MoodleResult<List<Map<String, dynamic>>>> getAssignmentGroups({
    required int courseId,
    required int assignmentId,
  }) async {
    return _wrap<List<Map<String, dynamic>>>(() async {
      final idToken = await auth.getIdToken();
      final response = await server.get(
        "/api/users/me/courses/$courseId/assignments/$assignmentId/groups",
        headers: {
          'Content-Type': 'application/json',
          'Authorization': 'Bearer $idToken',
        },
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
    }, name: 'MoodleIntegration:getAssignmentGroups');
  }

  Future<MoodleResult<List<dynamic>>> getUserActivities() async {
    return _wrap<List<dynamic>>(() async {
      final idToken = await auth.getIdToken();
      final response = await server.get(
        "/api/users/me/activities",
        headers: {
          'Content-Type': 'application/json',
          'Authorization': 'Bearer $idToken',
        },
        base: BaseUrl.server,
      );

      final data = response.data;
      if (!response.ok || data == null) {
        throw Exception(response.message ?? 'Failed to fetch activities');
      }
      if (data is List) return data;
      if (data is Map) return [data];
      return [];
    }, name: 'MoodleIntegration:getUserActivities');
  }

  Future<MoodleResult<List<dynamic>>> getUserCourseActivities() async {
    return _wrap<List<dynamic>>(() async {
      final idToken = await auth.getIdToken();
      final response = await server.get(
        "/api/users/me/courses/activities",
        headers: {
          'Content-Type': 'application/json',
          'Authorization': 'Bearer $idToken',
        },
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
    }, name: 'MoodleIntegration:getUserCourseActivities');
  }

  Future<MoodleResult<Map<String, dynamic>>> isTeacherForCourse(
    int courseId,
  ) async {
    return _wrap<Map<String, dynamic>>(() async {
      final idToken = await auth.getIdToken();
      final response = await server.get(
        "/api/users/me/courses/$courseId/is_teacher",
        headers: {
          'Content-Type': 'application/json',
          'courseid': '$courseId',
          'Authorization': 'Bearer $idToken',
        },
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
    }, name: 'MoodleIntegration:isTeacherForCourse');
  }

  Future<MoodleResult<Map<String, dynamic>>> getGroupingSettings({
    required int assignmentId,
  }) async {
    return _wrap<Map<String, dynamic>>(() async {
      final idToken = await auth.getIdToken();
      final response = await server.get(
        "/api/groupings/assignment/$assignmentId",
        headers: {
          'Content-Type': 'application/json',
          'Authorization': 'Bearer $idToken',
        },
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
    }, name: 'MoodleIntegration:getGroupingSettings');
  }

  Future<MoodleResult<Map<String, dynamic>>> saveGroupingSettings({
    required int assignmentId,
    required int courseId,
    int? groupingId,
    required Map<String, dynamic> settings,
  }) async {
    return _wrap<Map<String, dynamic>>(() async {
      final idToken = await auth.getIdToken();

      final payload = {
        'assignment_id': assignmentId,
        'course_id': courseId,
        'settings': settings,
      };

      if (groupingId != null) {
        payload['grouping_id'] = groupingId;
      }

      final response = await server.post(
        "/api/groupings/settings/",
        payload,
        headers: {
          'Content-Type': 'application/json',
          'Authorization': 'Bearer $idToken',
        },
        base: BaseUrl.server,
      );

      final data = response.data;
      if (!response.ok || data == null) {
        throw Exception(response.message ?? 'Failed to save grouping settings');
      }

      if (data is Map<String, dynamic>) return data;
      return {};
    }, name: 'MoodleIntegration:saveGroupingSettings');
  }
}

class MoodleIntegration {
  MoodleIntegration._();

  static final MoodleService _instance = MoodleService(
    server: Server.instance,
    auth: Auth.instance,
  );

  static Future<MoodleResult<Map<String, dynamic>>> verifyTicket(
    String ticket,
  ) async {
    return _instance.verifyTicket(ticket);
  }

  static Future<MoodleResult<void>> syncUserWithMoodle(
    Map<String, dynamic> moodleData,
  ) async {
    return _instance.syncUserWithMoodle(moodleData);
  }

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

  static Future<MoodleResult<List<Map<String, dynamic>>>> getAssignmentGroups({
    required int courseId,
    required int assignmentId,
  }) async {
    return _instance.getAssignmentGroups(
      courseId: courseId,
      assignmentId: assignmentId,
    );
  }

  static Future<MoodleResult<Map<String, dynamic>>> isTeacherForCourse(
    int courseId,
  ) async {
    return _instance.isTeacherForCourse(courseId: courseId);
  }

  static Future<MoodleResult<List<dynamic>>> getUserActivities() async {
    return _instance.getUserActivities();
  }

  static Future<MoodleResult<List<dynamic>>> getUserCourseActivities() async {
    return _instance.getUserCourseActivities();
  }

  static Future<MoodleResult<Map<String, dynamic>>> getGroupingSettings({
    required int assignmentId,
  }) async {
    return _instance.getGroupingSettings(assignmentId: assignmentId);
  }

  static Future<MoodleResult<Map<String, dynamic>>> saveGroupingSettings({
    required int assignmentId,
    required int courseId,
    int? groupingId,
    required Map<String, dynamic> settings,
  }) async {
    return _instance.saveGroupingSettings(
      assignmentId: assignmentId,
      courseId: courseId,
      groupingId: groupingId,
      settings: settings,
    );
  }
}

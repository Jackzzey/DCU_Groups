import 'dart:developer' as dev;
import 'package:dcu_groups/services/auth/auth.dart';
import 'package:dcu_groups/services/moodle_integration/moodle_result.dart';
import 'package:dcu_groups/services/server/server.dart';

class MoodleIntegration {
  static Future<MoodleResult<T>> _wrap<T>(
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

  static Future<MoodleResult<Map<String, dynamic>>> verifyTicket(
    String ticket,
  ) async {
    return _wrap<Map<String, dynamic>>(() async {
      final response = await Server.instance.get(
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

  static Future<MoodleResult<void>> syncUserWithMoodle(
    Map<String, dynamic> moodleData,
  ) async {
    return _wrap<void>(() async {
      final user = await Auth.fetchServerUser(Auth.user!);
      if (user == null) return;

      final moodleIdDynamic = moodleData["user"]?["id"];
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

      user.academic = user.academic.copyWith(moodleId: moodleId);

      final idToken = await Auth.getIdToken();
      final response = await Server.instance.patch(
        "/api/users/me/",
        user.toJson(),
        headers: {
          'Content-Type': 'application/json',
          'Authorization': 'Bearer $idToken',
        },
        base: BaseUrl.server,
      );

      if (!response.ok) {
        throw Exception(response.message ?? 'Failed to patch user');
      }
      ;
      Auth.serverUserNotifier.update(academic: user.academic);
    }, name: 'MoodleIntegration:syncUserWithMoodle');
  }

  static Future<MoodleResult<Map<String, dynamic>>> getUserCourse({
    required int courseId,
  }) async {
    return _wrap<Map<String, dynamic>>(() async {
      final idToken = await Auth.getIdToken();
      final response = await Server.instance.get(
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
      ;
      return data;
    }, name: 'MoodleIntegration:getUserCourse');
  }

  static Future<MoodleResult<List<dynamic>>> getUserCourses() async {
    return _wrap<List<dynamic>>(() async {
      final idToken = await Auth.getIdToken();
      final response = await Server.instance.get(
        "/api/users/me/courses",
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
      if (data is List) return data;
      if (data is Map) return [data];
      return [];
    }, name: 'MoodleIntegration:getUserCourses');
  }

  static Future<MoodleResult<Map<String, dynamic>>>
  getUserCourseWithAssignments({required int courseId}) async {
    return _wrap<Map<String, dynamic>>(() async {
      final idToken = await Auth.getIdToken();
      final response = await Server.instance.get(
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
      return data;
    }, name: 'MoodleIntegration:getUserCourseWithAssignments');
  }

  static Future<MoodleResult<Map<String, dynamic>>> getUserCourseAssignment({
    required int courseId,
    required int assignmentId,
  }) async {
    return _wrap<Map<String, dynamic>>(() async {
      final idToken = await Auth.getIdToken();
      final response = await Server.instance.get(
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
      return data;
    }, name: 'MoodleIntegration:getUserCourseAssignment');
  }

  static Future<MoodleResult<List<dynamic>>> getUserActivities() async {
    return _wrap<List<dynamic>>(() async {
      final idToken = await Auth.getIdToken();
      final response = await Server.instance.get(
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

  static Future<MoodleResult<List<dynamic>>> getUserCourseActivities() async {
    return _wrap<List<dynamic>>(() async {
      final idToken = await Auth.getIdToken();
      final response = await Server.instance.get(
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
}

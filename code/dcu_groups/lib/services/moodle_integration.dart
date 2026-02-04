// moodle stuff will go here in time

import 'dart:developer' as dev;
import 'package:dcu_groups/services/auth.dart';
import 'package:dcu_groups/flows/user_setup/user_notifier.dart';
import 'package:dcu_groups/models/user.dart';
import 'package:dcu_groups/services/server/server.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:web/web.dart' as web;

class MoodleIntegration {
  Map<String, dynamic>? _moodleData;
  Future<void> _verifyTicket(String ticket) async {
    dev.log('Exchanging ticket for session...', name: 'MoodleSync');

    try {
      final response = await Server.instance.get<dynamic>(
        '/local/redirector/api.php?ticket=$ticket',
        base: BaseUrl.moodle,
      );

      if (response.ok &&
          response.data != null &&
          response.data is Map<String, dynamic>) {
        dev.log('Ticket verified. Session established.', name: 'MoodleSync');
        _moodleData = response.data as Map<String, dynamic>;
        await _serverSync();
      } else {
        dev.log(
          'Ticket exchange failed: ${response.message ?? 'No data received'}',
          name: 'MoodleSync',
        );
      }
    } catch (e) {
      dev.log('Error verifying ticket: $e', name: 'MoodleSync');
    } finally {}
  }

  Future<void> _serverSync() async {
    final idToken = await Auth.getIdToken();
    final headers = {
      'Content-Type': 'application/json',
      'Authorization': 'Bearer $idToken',
    };

    dev.log(
      'Auth.serverUser (cached): ${Auth.serverUser}',
      name: 'UserSetup:Auth',
    );

    User? serverUser = await Auth.fetchServerUser(Auth.user!);
    dev.log(
      'Fetched serverUser from backend: $serverUser',
      name: 'UserSetup:Auth',
    );

    if (serverUser != null) {
      final moodleIdDynamic = _moodleData?["user"]?["id"];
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

      dev.log('Resolved Moodle ID: $moodleId', name: 'UserSetup:Moodle');

      serverUser.academic = serverUser.academic.copyWith(moodleId: moodleId);

      dev.log(
        "Patching server user with Moodle ID: $moodleId, Firebase UID: ${serverUser.firebaseUid}",
        name: 'UserSetup:Patch',
      );

      final response = await Server.instance.patch<Map<String, dynamic>>(
        "/api/users/me/",
        serverUser.toJson(),
        headers: headers,
        base: BaseUrl.server,
      );

      if (response.ok) {
        final data = response.data;
        if (data != null) {
          dev.log(
            "Patch successful. Server returned: $data",
            name: 'UserSetup:Patch',
          );
          // widget.userNotifier.update(academic: serverUser.academic);
        } else {
          dev.log(
            "Patch failed: server returned null data",
            name: 'UserSetup:Patch',
            level: 1000,
          );
          throw Exception("Server returned empty data on patch");
        }
      } else {
        dev.log(
          "Patch failed: ${response.message}",
          name: 'UserSetup:Patch',
          level: 1000,
        );
        throw Exception(response.message ?? "Failed to patch user");
      }
    } else {
      dev.log(
        "No serverUser found to patch",
        name: 'UserSetup:Auth',
        level: 900,
      );
    }
  }

  static Future<List<dynamic>> getCourse({required int courseId}) async {
    final idToken = await Auth.getIdToken();
    final headers = {
      'Content-Type': 'application/json',
      'Authorization': 'Bearer $idToken',
    };

    final response = await Server.instance.get(
      "/api/users/me/courses",
      headers: headers,
      base: BaseUrl.server,
    );

    if (response.ok) {
      final data = response.data;
      if (data != null) {
        dev.log(
          "GET successful. Server returned: $data",
          name: 'MoodleIntegration:getUserCourses',
        );
        if (data is List) return data;
        if (data is Map) return [data];
        return [];
      } else {
        final e = "GET failed: server returned null data";
        dev.log(e, name: 'MoodleIntegration:getUserCourses', level: 1000);
        throw Exception(e);
      }
    } else {
      final e = "GET failed: ${response.message}";
      dev.log(e, name: 'MoodleIntegration:getUserCourses', level: 1000);
      throw Exception(e);
    }
  }

  static Future<Map<String, dynamic>> getUserCourse({
    required int courseId,
  }) async {
    final idToken = await Auth.getIdToken();
    final headers = {
      'Content-Type': 'application/json',
      'Authorization': 'Bearer $idToken',
    };

    final response = await Server.instance.get(
      "/api/users/me/courses/$courseId",
      headers: headers,
      base: BaseUrl.server,
    );

    if (response.ok) {
      final data = response.data;
      if (data != null) {
        dev.log(
          "GET successful. Server returned: $data",
          name: 'MoodleIntegration:getUserCourse',
        );
        return data;
      } else {
        final e = "GET failed: server returned null data";
        dev.log(e, name: 'MoodleIntegration:getUserCourse', level: 1000);
        throw Exception(e);
      }
    } else {
      final e = "GET failed: ${response.message}";
      dev.log(e, name: 'MoodleIntegration:getUserCourse', level: 1000);
      throw Exception(e);
    }
  }

  static Future<Map<String, dynamic>> getUserCourseWithAssignments({
    required int courseId,
  }) async {
    final idToken = await Auth.getIdToken();
    final headers = {
      'Content-Type': 'application/json',
      'Authorization': 'Bearer $idToken',
    };

    final response = await Server.instance.get(
      "/api/users/me/courses/$courseId/assignments",
      headers: headers,
      base: BaseUrl.server,
    );

    if (response.ok) {
      final data = response.data;
      if (data != null) {
        dev.log(
          "GET successful. Server returned: $data",
          name: 'MoodleIntegration:getUserCourseWithAssignments',
        );
        return data;
      } else {
        final e = "GET failed: server returned null data";
        dev.log(
          e,
          name: 'MoodleIntegration:getUserCourseWithAssignments',
          level: 1000,
        );
        throw Exception(e);
      }
    } else {
      final e = "GET failed: ${response.message}";
      dev.log(
        e,
        name: 'MoodleIntegration:getUserCourseWithAssignments',
        level: 1000,
      );
      throw Exception(e);
    }
  }

  static Future<Map<String, dynamic>> getUserCourseAssignment({
    required int courseId,
    required int assignmentId,
  }) async {
    final idToken = await Auth.getIdToken();
    final headers = {
      'Content-Type': 'application/json',
      'Authorization': 'Bearer $idToken',
    };

    final response = await Server.instance.get(
      "/api/users/me/courses/$courseId/assignments/$assignmentId",
      headers: headers,
      base: BaseUrl.server,
    );

    if (response.ok) {
      final data = response.data;
      if (data != null) {
        dev.log(
          "GET successful. Server returned: $data",
          name: 'MoodleIntegration:getUserCourseAssignment',
        );
        return data;
      } else {
        final e = "GET failed: server returned null data";
        dev.log(
          e,
          name: 'MoodleIntegration:getUserCourseAssignment',
          level: 1000,
        );
        throw Exception(e);
      }
    } else {
      final e = "GET failed: ${response.message}";
      dev.log(
        e,
        name: 'MoodleIntegration:getUserCourseAssignment',
        level: 1000,
      );
      throw Exception(e);
    }
  }

  static Future<List<dynamic>> getUserCourses() async {
    final idToken = await Auth.getIdToken();
    final headers = {
      'Content-Type': 'application/json',
      'Authorization': 'Bearer $idToken',
    };

    final response = await Server.instance.get(
      "/api/users/me/courses",
      headers: headers,
      base: BaseUrl.server,
    );

    if (response.ok) {
      final data = response.data;
      if (data != null) {
        dev.log(
          "GET successful. Server returned: $data",
          name: 'MoodleIntegration:getUserCourses',
        );
        if (data is List) return data;
        if (data is Map) return [data];
        return [];
      } else {
        final e = "GET failed: server returned null data";
        dev.log(e, name: 'MoodleIntegration:getUserCourses', level: 1000);
        throw Exception(e);
      }
    } else {
      final e = "GET failed: ${response.message}";
      dev.log(e, name: 'MoodleIntegration:getUserCourses', level: 1000);
      throw Exception(e);
    }
  }

  static Future<List<dynamic>> getUserActivities() async {
    final idToken = await Auth.getIdToken();
    final headers = {
      'Content-Type': 'application/json',
      'Authorization': 'Bearer $idToken',
    };

    final response = await Server.instance.get(
      "/api/users/me/activities",
      headers: headers,
      base: BaseUrl.server,
    );

    if (response.ok) {
      final data = response.data;
      if (data != null) {
        dev.log(
          "GET successful. Server returned: $data",
          name: 'MoodleIntegration:getUserActivities',
        );
        if (data is List) return data;
        if (data is Map) return [data];
        return [];
      } else {
        final e = "GET failed: server returned null data";
        dev.log(e, name: 'MoodleIntegration:getUserActivities', level: 1000);
        throw Exception(e);
      }
    } else {
      final e = "GET failed: ${response.message}";
      dev.log(e, name: 'MoodleIntegration:getUserActivities', level: 1000);
      throw Exception(e);
    }
  }

  static Future<List<dynamic>> getUserCourseActivities() async {
    final idToken = await Auth.getIdToken();
    final headers = {
      'Content-Type': 'application/json',
      'Authorization': 'Bearer $idToken',
    };

    final response = await Server.instance.get(
      "/api/users/me/courses/activities",
      headers: headers,
      base: BaseUrl.server,
    );

    if (response.ok) {
      final data = response.data;
      if (data != null) {
        dev.log(
          "GET successful. Server returned: $data",
          name: 'MoodleIntegration:getUserCourseActivities',
        );
        if (data is List) return data;
        if (data is Map) return [data];
        return [];
      } else {
        final e = "GET failed: server returned null data";
        dev.log(
          e,
          name: 'MoodleIntegration:getUserCourseActivities',
          level: 1000,
        );
        throw Exception(e);
      }
    } else {
      final e = "GET failed: ${response.message}";
      dev.log(
        e,
        name: 'MoodleIntegration:getUserCourseActivities',
        level: 1000,
      );
      throw Exception(e);
    }
  }
}

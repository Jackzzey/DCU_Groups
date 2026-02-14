import 'dart:developer' as dev;
import 'package:dcu_groups/services/server/server.dart';
import 'package:dcu_groups/services/auth/auth.dart';
import 'package:dcu_groups/services/db/models/user.dart';
import 'package:dcu_groups/services/moodle_integration/moodle_integration.dart';

class CourseDatabaseService {
  final Server server;
  final AuthService auth;

  CourseDatabaseService({required this.server, required this.auth});

  Future<T?> _wrap<T>(
    Future<T?> Function() fn, {
    required String logLabel,
  }) async {
    try {
      return await fn();
    } catch (e) {
      dev.log(
        'CourseDatabase error during $logLabel: $e',
        name: 'CourseDatabase',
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

  Future<List<Course>> getCoursesWithMoodleSync() async {
    // 1. Get courses from local DB
    //final localCourses = await _getLocalCourses();

    // 2. Get courses from Moodle
    final moodleResult = await MoodleIntegration.getUserCourses();
    if (!moodleResult.ok) {
      throw Exception('Failed to fetch Moodle courses: $moodleResult');
    }

    // 3. Find courses in Moodle not in DB
    final moodleCoursesRaw = moodleResult.data ?? [];
    final moodleCourses = moodleCoursesRaw.map((json) {
      return Course(
        code: json['code'] ?? '',
        name: json['name'] ?? '',
        semester: json['semester'] ?? '',
      );
    }).toList();

    return [...moodleCourses];

    // final newCourses = moodleCourses
    //     .where((m) => !localCourses.any((c) => c.code == m.code))
    //     .toList();

    // for (var course in newCourses) {
    //   await _insertCourse(course);
    // }

    // //Return combined list
    // return [...localCourses, ...newCourses];
  }

  Future<List<Course>> _getLocalCourses() async {
    final response = await server.get<List<dynamic>>(
      '/api/courses/',
      headers: await _getHeaders(),
    );

    if (response.ok && response.data != null) {
      return response.data!.map((j) => Course.fromJson(j)).toList();
    }
    return [];
  }

  Future<List<Course>> _getMoodleCourses() async {
    final response = await server.get<List<dynamic>>(
      '/api/moodle/courses/', // Moodle endpoint
      headers: await _getHeaders(),
    );

    if (response.ok && response.data != null) {
      return response.data!.map((j) => Course.fromJson(j)).toList();
    }
    return [];
  }

  Future<void> _insertCourse(Course course) async {
    await server.post<Map<String, dynamic>>(
      '/api/courses/',
      course.toJson(),
      headers: await _getHeaders(),
    );
  }

  /// Fetch assignments for a specific course
  Future<List<Assignment>> getAssignmentsForCourse(String courseCode) async {
    final result = await _wrap(() async {
      final response = await server.get<List<dynamic>>(
        '/api/courses/$courseCode/assignments/',
        headers: await _getHeaders(),
        base: BaseUrl.server,
      );
      final data = response.data;
      if (response.ok && data != null) {
        return data.map((j) => Assignment.fromJson(j)).toList();
      }
      return null;
    }, logLabel: 'getAssignmentsForCourse');
    return result ?? [];
  }
}

class CourseDatabase {
  final MoodleIntegration moodleIntegration;
  CourseDatabase({required this.moodleIntegration});

  static final CourseDatabaseService _service = CourseDatabaseService(
    server: Server.instance,
    auth: Auth.instance,
  );

  static CourseDatabaseService get instance => _service;

  static Future<List<Course>> getCoursesWithMoodleSync() =>
      _service.getCoursesWithMoodleSync();
  static Future<List<Assignment>> getAssignmentsForCourse(String courseCode) =>
      _service.getAssignmentsForCourse(courseCode);
}

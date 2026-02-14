import 'package:dcu_groups/services/moodle_integration/moodle_integration.dart';

enum UserRole { teacher, student }

class RoleGuard {
  static final Map<int, UserRole> _cachedRoles = {};

  static Future<UserRole> getRole({int? courseId}) async {
    if (courseId != null) {
      final cachedRole = _cachedRoles[courseId];
      if (cachedRole != null) return cachedRole;

      final result = await MoodleIntegration.isTeacherForCourse(courseId);

      final isTeacher =
          result.ok &&
          result.data != null &&
          result.data!['is_teacher'] == true;

      final role = isTeacher ? UserRole.teacher : UserRole.student;

      _cachedRoles[courseId] = role;
      return role;
    } else {
      throw ArgumentError('courseId cannot be null if the role is not cached.');
    }
  }

  static void clearCache() {
    _cachedRoles.clear();
  }
}

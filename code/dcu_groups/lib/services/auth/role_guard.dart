import 'package:dcu_groups/services/moodle_integration/moodle_integration.dart';

enum UserRole { teacher, student }

class RoleGuard {
  static UserRole? _cachedRole;

  static Future<UserRole> getRole() async {
    if (_cachedRole != null) return _cachedRole!;

    final result = await MoodleIntegration.isTeacherForCourse();

    final isTeacher =
        result.ok && result.data != null && result.data!['is_teacher'] == true;

    _cachedRole = isTeacher ? UserRole.teacher : UserRole.student;
    return _cachedRole!;
  }

  static void clearCache() {
    _cachedRole = null;
  }
}

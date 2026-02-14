import 'package:flutter/material.dart';
import 'package:dcu_groups/services/auth/role_guard.dart';

class CourseTeacherOnly extends StatelessWidget {
  final int courseId;
  final Widget child;

  const CourseTeacherOnly({
    super.key,
    required this.courseId,
    required this.child,
  });

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<UserRole>(
      future: RoleGuard.getRole(courseId: courseId),
      builder: (context, snapshot) {
        if (!snapshot.hasData) {
          return const SizedBox(
            height: 120,
            child: Center(child: CircularProgressIndicator()),
          );
        }

        if (snapshot.hasData) {
          debugPrint('User role resolved: ${snapshot.data}');
        }

        return snapshot.data == UserRole.teacher
            ? child
            : const SizedBox.shrink();
      },
    );
  }
}

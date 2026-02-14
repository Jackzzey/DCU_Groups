import 'package:flutter/material.dart';
import 'package:dcu_groups/services/auth/role_guard.dart';

class RoleGuardedRoute extends StatelessWidget {
  final Widget teacherPage;
  final Widget studentPage;

  const RoleGuardedRoute({
    super.key,
    required this.teacherPage,
    required this.studentPage,
  });

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<UserRole>(
      future: RoleGuard.getRole(),
      builder: (context, snapshot) {
        if (!snapshot.hasData) {
          return const Scaffold(
            body: Center(child: CircularProgressIndicator()),
          );
        }

        return snapshot.data == UserRole.teacher ? teacherPage : studentPage;
      },
    );
  }
}

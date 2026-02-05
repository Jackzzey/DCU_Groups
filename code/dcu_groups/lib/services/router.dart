import 'package:dcu_groups/flows/group_setup/group_setup_flow.dart';
import 'package:dcu_groups/flows/user_setup/user_setup_flow.dart';
import 'package:dcu_groups/screens/academic/academic_screen.dart';
import 'package:dcu_groups/screens/academic/screens/activity/activity_screen.dart';
import 'package:dcu_groups/screens/academic/screens/course/course_screen.dart';
import 'package:dcu_groups/screens/dashboard/dashboard_screen.dart';
import 'package:dcu_groups/screens/group/group_screen.dart';
import 'package:dcu_groups/screens/landing/landing_screen.dart';
import 'package:dcu_groups/screens/settings/settings_screen.dart';
import 'package:go_router/go_router.dart';

final router = GoRouter(
  initialLocation: '/landing',
  routes: [
    GoRoute(path: '/', builder: (context, state) => const DashboardScreen()),
    GoRoute(
      path: '/landing',
      builder: (context, state) => const LandingScreen(),
    ),
    GoRoute(
      path: '/dashboard',
      builder: (context, state) => const DashboardScreen(),
    ),
    GoRoute(
      path: '/settings',
      builder: (context, state) => const SettingsScreen(),
    ),
    GoRoute(
      path: '/academia',
      builder: (context, state) => const AcademicScreen(),
    ),
    GoRoute(
      path: '/user/setup',
      builder: (context, state) => UserSetupFlow(currentStep: 'auth'),
    ),
    GoRoute(
      path: '/user/setup/:step',
      builder: (context, state) {
        final step = state.pathParameters['step']!;
        return UserSetupFlow(currentStep: step);
      },
    ),
    GoRoute(
      path: '/group/setup',
      name: 'group-setup',
      builder: (context, state) => GroupSetupFlow(currentStep: "group-details"),
    ),
    GoRoute(
      path: '/group/setup/:step',
      name: 'group-setup-step',
      builder: (context, state) {
        final step = state.pathParameters['step']!;
        return GroupSetupFlow(currentStep: step);
      },
    ),
    GoRoute(
      path: '/group/:groupId',
      name: 'group',
      builder: (context, state) {
        final groupId = state.pathParameters['groupId']!;
        return GroupScreen(groupId: groupId);
      },
    ),
    GoRoute(
      path: '/course/:courseId',
      name: 'course',
      builder: (context, state) {
        final courseIdStr = state.pathParameters['courseId']!;
        final courseId = int.tryParse(courseIdStr);
        if (courseId == null) throw Exception("invalid courseId in url");
        return CourseScreen(courseId: courseId);
      },
      routes: [
        GoRoute(
          path: 'assignment/:assignmentId',
          name: 'assignment',
          builder: (context, state) {
            final courseId = int.parse(state.pathParameters['courseId']!);
            final assignmentId = int.parse(
              state.pathParameters['assignmentId']!,
            );
            return ActivityScreen(
              courseId: courseId,
              assignmentId: assignmentId,
            );
          },
        ),
      ],
    ),
  ],
);

import 'package:dcu_groups/flows/group_setup/group_setup_flow.dart';
import 'package:dcu_groups/flows/user_setup/user_setup_flow.dart';
import 'package:dcu_groups/screens/academic/academic_screen.dart';
import 'package:dcu_groups/screens/academic/screens/activity/activity_screen.dart';
import 'package:dcu_groups/screens/academic/screens/activity/screens/academic_teacher_group_page.dart';
import 'package:dcu_groups/screens/academic/screens/activity/screens/academic_user_group_page.dart';
import 'package:dcu_groups/screens/academic/screens/course/course_screen.dart';
import 'package:dcu_groups/screens/dashboard/dashboard_screen.dart';
import 'package:dcu_groups/screens/discover/discover_screen.dart';
import 'package:dcu_groups/screens/friends/friends_screen.dart';
import 'package:dcu_groups/screens/group/group_screen.dart';
import 'package:dcu_groups/screens/landing/landing_screen.dart';
import 'package:dcu_groups/screens/login/login_screen.dart';
import 'package:dcu_groups/screens/not_found/not_found_screen.dart';
import 'package:dcu_groups/screens/server_down/server_down_screen.dart';
import 'package:dcu_groups/screens/settings/settings_screen.dart';
import 'package:dcu_groups/services/auth/auth.dart';
import 'package:dcu_groups/services/router/redirect.dart';
import 'package:go_router/go_router.dart';
import 'dart:developer' as dev;

final router = GoRouter(
  initialLocation: '/',
  refreshListenable: Auth.serverUserNotifier,
  routes: [
    GoRoute(path: '/', builder: (context, state) => const LandingScreen()),
    GoRoute(
      path: '/landing',
      builder: (context, state) => const LandingScreen(),
    ),
    GoRoute(path: '/login', builder: (context, state) => const LoginScreen()),
    GoRoute(
      path: '/dashboard',
      builder: (context, state) => const DashboardScreen(),
    ),
    GoRoute(
      path: '/discover',
      builder: (context, state) => const DiscoverScreen(),
    ),
    GoRoute(
      path: '/settings',
      builder: (context, state) => const SettingsScreen(),
    ),
    GoRoute(
      path: '/friends',
      builder: (context, state) => const FriendsScreen(),
    ),
    GoRoute(
      path: '/academia',
      builder: (context, state) => const AcademicScreen(),
      routes: [
        GoRoute(
          path: '/teacher-setup',
          builder: (context, state) {
            final courseId = int.tryParse(
              state.uri.queryParameters['courseId'] ?? '',
            );
            final assignmentId = int.tryParse(
              state.uri.queryParameters['assignmentId'] ?? '',
            );
            return TeacherGroupSetupPage(
              courseId: courseId,
              assignmentId: assignmentId,
            );
          },
        ),
      ],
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
      builder: (context, state) => GroupSetupFlow(),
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
            final courseId = int.tryParse(state.pathParameters['courseId'] ?? '');
            final assignmentId = int.tryParse(state.pathParameters['assignmentId'] ?? '');
            if (courseId == null || assignmentId == null) throw Exception('invalid route parameters');
            return ActivityScreen(
              courseId: courseId,
              assignmentId: assignmentId,
            );
          },
          routes: [
            GoRoute(
              path: 'user-groups',
              name: 'user-groups',
              builder: (context, state) {
                final courseId = int.tryParse(state.pathParameters['courseId'] ?? '');
                final assignmentId = int.tryParse(state.pathParameters['assignmentId'] ?? '');
                if (courseId == null || assignmentId == null) throw Exception('invalid route parameters');
                return UserGroupsPage(
                  courseId: courseId,
                  assignmentId: assignmentId,
                );
              },
            ),
          ],
        ),
      ],
    ),
    GoRoute(
      path: '/server-down',
      builder: (context, state) => const ServerDownScreen(),
    ),
    GoRoute(
      path: '/404',
      builder: (context, state) =>
          NotFoundScreen(path: state.uri.queryParameters['path']),
    ),
  ],
  errorBuilder: (context, state) => NotFoundScreen(path: state.matchedLocation),
  redirect: (context, state) {
    final firebaseUser = Auth.user;
    final serverUser = Auth.serverUser;

    return appRedirect(
      location: state.uri.path,
      hasFirebaseAuth: firebaseUser != null,
      hasServerUser: serverUser != null,
      firebaseUid: firebaseUser?.uid,
      serverUserId: serverUser?.firebaseUid,
    );
  },
);

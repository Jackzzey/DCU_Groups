import 'package:dcu_groups/flows/group_setup/group_setup_flow.dart';
import 'package:dcu_groups/flows/user_setup/user_setup_flow.dart';
import 'package:dcu_groups/screens/academic/academic_screen.dart';
import 'package:dcu_groups/screens/academic/screens/activity/activity_screen.dart';
import 'package:dcu_groups/screens/academic/screens/course/course_screen.dart';
import 'package:dcu_groups/screens/dashboard/dashboard_screen.dart';
import 'package:dcu_groups/screens/group/group_screen.dart';
import 'package:dcu_groups/screens/landing/landing_screen.dart';
import 'package:dcu_groups/screens/login/login_screen.dart';
import 'package:dcu_groups/screens/not_found/not_found_screen.dart';
import 'package:dcu_groups/screens/server_down/server_down_screen.dart';
import 'package:dcu_groups/screens/settings/settings_screen.dart';
import 'package:dcu_groups/services/auth/auth.dart';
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
    final location = state.uri.path;

    final hasFirebaseAuth = firebaseUser != null;
    final hasServerUser = serverUser != null;
    final isFullyAuthenticated = hasFirebaseAuth && hasServerUser;

    dev.log(
      'redirect called',
      name: 'Router',
      error: {
        'location': location,
        'hasFirebaseAuth': hasFirebaseAuth,
        'hasServerUser': hasServerUser,
        'isFullyAuthenticated': isFullyAuthenticated,
        'firebaseUid': firebaseUser?.uid,
        'serverUserId': serverUser?.firebaseUid,
      },
    );
    const publicRoutes = ['/', '/landing', '/login', '/404', '/server-down'];
    final isUserSetupRoute = location.startsWith('/user/setup');

    if (publicRoutes.contains(location)) {
      if (isFullyAuthenticated && location == '/login') {
        dev.log(
          'Redirecting to /dashboard (already authenticated)',
          name: 'Router',
        );
        return '/dashboard';
      }
      if (hasFirebaseAuth && !hasServerUser && location == '/login') {
        dev.log(
          'Redirecting to /user/setup/identity (needs setup)',
          name: 'Router',
        );
        return '/user/setup/identity';
      }
      dev.log('Allowing public route', name: 'Router');
      return null;
    }

    if (isUserSetupRoute) {
      if (!hasFirebaseAuth) {
        dev.log(
          'Redirecting to /login (no Firebase auth for setup)',
          name: 'Router',
        );
        return '/login';
      }
      if (hasServerUser) {
        dev.log(
          'Redirecting to /dashboard (allow edit after re-auth)',
          name: 'Router',
        );
        return null;
      }
      dev.log('Allowing user setup route', name: 'Router');
      return null;
    }
    if (!hasFirebaseAuth) {
      dev.log('Redirecting to /login (no Firebase auth)', name: 'Router');
      return '/login';
    }

    if (!hasServerUser) {
      dev.log(
        'Redirecting to /user/setup/identity (no server user)',
        name: 'Router',
      );
      return '/user/setup/identity';
    }
    dev.log('No redirect (fully authenticated)', name: 'Router');
    return null;
  },
);

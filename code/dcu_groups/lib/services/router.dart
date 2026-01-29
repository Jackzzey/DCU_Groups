import 'package:dcu_groups/flows/user_setup/user_setup_flow.dart';
import 'package:dcu_groups/screens/academic/academic_screen.dart';
import 'package:dcu_groups/screens/dashboard/dashboard_screen.dart';
import 'package:dcu_groups/screens/group/group_screen.dart';
import 'package:dcu_groups/screens/landing/landing_screen.dart';
import 'package:dcu_groups/screens/settings/settings_screen.dart';
import 'package:go_router/go_router.dart';

final router = GoRouter(
<<<<<<< HEAD
  routes: [
    GoRoute(path: '/', builder: (context, state) => const DashboardScreen()),
=======
  initialLocation: '/landing',
  routes: [
    GoRoute(path: '/', builder: (context, state) => const DashboardScreen()),
    GoRoute(
      path: '/landing',
      builder: (context, state) => const LandingScreen(),
    ),
>>>>>>> landing-page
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
      path: '/group/:groupId',
      name: 'group',
      builder: (context, state) {
        final groupId = state.pathParameters['groupId']!;
        return GroupScreen(groupId: groupId);
      },
    ),
  ],
);

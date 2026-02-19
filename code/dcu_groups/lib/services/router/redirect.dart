import 'dart:developer' as dev;
import 'package:dcu_groups/services/server/connection.dart';
import 'package:dcu_groups/services/server/server.dart';

Future<String?> appRedirect({
  required String location,
  required bool hasFirebaseAuth,
  required bool hasServerUser,
  String? firebaseUid,
  String? serverUserId,
}) async {
  final isFullyAuthenticated = hasFirebaseAuth && hasServerUser;

  dev.log(
    'redirect called',
    name: 'Router',
    error: {
      'location': location,
      'hasFirebaseAuth': hasFirebaseAuth,
      'hasServerUser': hasServerUser,
      'isFullyAuthenticated': isFullyAuthenticated,
      'firebaseUid': firebaseUid,
      'serverUserId': serverUserId,
    },
  );

  const publicRoutes = ['/', '/landing', '/login', '/404', '/server-down'];
  final isUserSetupRoute = location.startsWith('/user/setup');
  if (!ConnectionService.instance.isConnected) {
    return '/server-down';
  }
  if (publicRoutes.contains(location)) {
    if (isFullyAuthenticated && location == '/login') {
      dev.log('Redirecting to /dashboard', name: 'Router');
      return '/dashboard';
    }

    if (hasFirebaseAuth && !hasServerUser && location == '/login') {
      dev.log('Redirecting to user setup', name: 'Router');
      return '/user/setup/identity';
    }

    dev.log('Allowing public route', name: 'Router');
    return null;
  }

  if (isUserSetupRoute) {
    if (!hasFirebaseAuth) {
      dev.log('Redirecting to /login', name: 'Router');
      return '/login';
    }

    dev.log('Allowing setup route', name: 'Router');
    return null;
  }

  if (!hasFirebaseAuth) {
    dev.log('Redirecting to /login', name: 'Router');
    return '/login';
  }

  if (!hasServerUser) {
    dev.log('Redirecting to setup', name: 'Router');
    return '/user/setup/identity';
  }

  dev.log('No redirect', name: 'Router');
  return null;
}

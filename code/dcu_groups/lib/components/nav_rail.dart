import 'package:dcu_groups/screens/dashboard_screen.dart';
import 'package:dcu_groups/screens/settings_screen.dart';
import 'package:dcu_groups/types/screen_info.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

class NavRail extends StatelessWidget {
  const NavRail({super.key});

  final List<ScreenInfo> screens = const [
    DashboardScreen.info,
    SettingsScreen.info,
  ];

  void _handleOnDestinationSelected(BuildContext context, int index) {
    final currentPath = GoRouter.of(
      context,
    ).routeInformationProvider.value.uri.path;

    final screen = screens[index];
    assert(screen.routeName.startsWith('/'), 'Route must start with "/"');

    if (currentPath != screen.routeName) {
      context.go(screen.routeName);
    }
  }

  @override
  Widget build(BuildContext context) {
    final currentPath = GoRouter.of(
      context,
    ).routeInformationProvider.value.uri.path;

    final destinations = screens
        .map(
          (screen) => NavigationRailDestination(
            icon: Icon(screen.navIcon),
            label: Text(screen.navLabel),
          ),
        )
        .toList();

    final selectedIndex = screens.indexWhere(
      (screen) => screen.routeName == currentPath,
    );
    return NavigationRail(
      backgroundColor: Theme.of(context).colorScheme.surfaceContainer,
      destinations: destinations,
      selectedIndex: selectedIndex >= 0 ? selectedIndex : 0,
      onDestinationSelected: (index) =>
          _handleOnDestinationSelected(context, index),
    );
  }
}

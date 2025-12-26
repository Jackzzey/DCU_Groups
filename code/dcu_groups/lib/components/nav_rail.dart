import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

class NavRail extends StatelessWidget {
  const NavRail({super.key});

  final Map<int, String> destinationRouteMap = const {
    0: "/dashboard",
    1: "/settings",
  };

  void _handleOnDestinationSelected(BuildContext context, int index) {
    final currentPath = GoRouter.of(
      context,
    ).routeInformationProvider.value.uri.path;
    assert(
      destinationRouteMap.containsKey(index),
      'No route defined for drawer index $index',
    );
    final String routeName = destinationRouteMap[index]!;
    if (currentPath != routeName) {
      context.go(routeName);
    }
  }

  @override
  Widget build(BuildContext context) {
    final currentPath = GoRouter.of(
      context,
    ).routeInformationProvider.value.uri.path;

    assert(
      destinationRouteMap.isNotEmpty,
      'destinationRouteMap must not be empty',
    );
    assert(
      destinationRouteMap.values.every((r) => r.startsWith('/')),
      'All routes must start with "/"',
    );

    final selectedIndex = destinationRouteMap.entries
        .firstWhere(
          (entry) => entry.value == currentPath,
          orElse: () => const MapEntry(0, '/dashboard'),
        )
        .key;
    return NavigationRail(
      backgroundColor: Theme.of(context).colorScheme.surfaceContainer,
      destinations: [
        NavigationRailDestination(
          icon: Icon(Icons.home),
          label: Text('Dashboard'),
        ),
        NavigationRailDestination(
          icon: Icon(Icons.settings),
          label: Text('Settings'),
        ),
      ],
      selectedIndex: selectedIndex,
      onDestinationSelected: (index) =>
          _handleOnDestinationSelected(context, index),
    );
  }
}

import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

class NavDrawer extends StatelessWidget {
  const NavDrawer({super.key});

  final Map<int, String> destinationRouteMap = const {
    0: "/dashboard",
    1: "/settings",
  };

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

    return NavigationDrawer(
      selectedIndex: selectedIndex,
      onDestinationSelected: (int index) {
        Navigator.pop(context); // close drawer
        assert(
          destinationRouteMap.containsKey(index),
          'No route defined for drawer index $index',
        );
        final String routeName = destinationRouteMap[index]!;
        if (currentPath != routeName) {
          context.go(routeName);
        }
      },
      children: const [
        Padding(
          padding: EdgeInsets.fromLTRB(16, 24, 16, 8),
          child: Text(
            'Menu',
            style: TextStyle(fontSize: 24, fontWeight: FontWeight.w600),
          ),
        ),
        Divider(),
        NavigationDrawerDestination(
          icon: Icon(Icons.home),
          label: Text('Dashboard'),
        ),
        NavigationDrawerDestination(
          icon: Icon(Icons.settings),
          label: Text('Settings'),
        ),
      ],
    );
  }
}

import 'package:dcu_groups/components/navigation/nav.dart';
import 'package:flutter/material.dart';

class NavRail extends StatelessWidget {
  const NavRail({super.key});

  @override
  Widget build(BuildContext context) {
    final destinations = Nav.screens.map((screen) {
      return NavigationRailDestination(
        icon: Icon(screen.navIcon),
        label: Text(screen.navLabel),
      );
    }).toList();

    return Hero(
      tag: "nav-rail-hero",
      child: Material(
        child: NavigationRail(
          backgroundColor: Theme.of(context).colorScheme.surfaceContainer,
          destinations: destinations,
          selectedIndex: Nav.getSelectedIndex(context),
          onDestinationSelected: (index) =>
              Nav.handleDestinationSelect(context, index, false),
        ),
      ),
    );
  }
}

import 'package:dcu_groups/components/navigation/nav.dart';
import 'package:flutter/material.dart';

class NavDrawer extends StatelessWidget {
  const NavDrawer({super.key});

  @override
  Widget build(BuildContext context) {
    final destinations = Nav.screens
        .map(
          (screen) => NavigationDrawerDestination(
            icon: Icon(screen.navIcon),
            label: Text(screen.navLabel),
          ),
        )
        .toList();
    return NavigationDrawer(
      selectedIndex: Nav.getSelectedIndex(context),
      onDestinationSelected: (int index) =>
          Nav.handleDestinationSelect(context, index, true),
      children: [
        const Padding(
          padding: EdgeInsets.fromLTRB(16, 24, 16, 8),
          child: Text(
            'Menu',
            style: TextStyle(fontSize: 24, fontWeight: FontWeight.w600),
          ),
        ),
        const Divider(),
        ...destinations,
      ],
    );
  }
}

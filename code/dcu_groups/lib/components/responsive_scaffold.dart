import 'package:dcu_groups/components/app_bar.dart';
import 'package:dcu_groups/components/navigation/nav_drawer.dart';
import 'package:dcu_groups/components/navigation/nav_rail.dart';
import 'package:flutter/material.dart';

class ResponsiveScaffold extends StatelessWidget {
  final String title;
  final Widget body;
  final bool showFab;

  const ResponsiveScaffold({
    super.key,
    required this.title,
    required this.body,
    this.showFab = false,
  });

  @override
  Widget build(BuildContext context) {
    final width = MediaQuery.of(context).size.width;

    final bool useDrawer = width < 600;
    final bool useRail = width >= 600;

    return Scaffold(
      appBar: CustomAppBar(title: title),
      drawer: useDrawer ? const NavDrawer() : null,
      body: useRail
          ? Row(
              children: [
                const NavRail(),
                Expanded(child: body),
              ],
            )
          : Material(child: body),
      floatingActionButton: showFab
          ? FloatingActionButton(
              onPressed: () {},
              tooltip: 'Create',
              child: const Icon(Icons.add),
            )
          : null,
    );
  }
}

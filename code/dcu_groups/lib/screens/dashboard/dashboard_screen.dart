import 'package:dcu_groups/components/responsive_scaffold.dart';
import 'package:dcu_groups/interfaces/nav_screen.dart';
import 'package:dcu_groups/screens/dashboard/components/group_card.dart';
import 'package:dcu_groups/screens/dashboard/components/group_card_portrait.dart';
import 'package:dcu_groups/types/screen_info.dart';
import 'package:flutter/material.dart';

class DashboardScreen extends StatefulWidget implements NavScreen {
  const DashboardScreen({super.key});

  @override
  final String title = "Dashboard";

  static ScreenInfo get info => const ScreenInfo(
    routeName: '/dashboard',
    navLabel: 'Dashboard',
    navIcon: Icons.home,
  );

  @override
  State<DashboardScreen> createState() => _DashboardScreenState();
}

class _DashboardScreenState extends State<DashboardScreen> {
  @override
  Widget build(BuildContext context) {
    return ResponsiveScaffold(
      title: widget.title,
      body: const Center(
        child: Row(children: [GroupCard(), GroupCardPortrait()]),
      ),
      showFab: false,
    );
  }
}

import 'package:dcu_groups/components/responsive_scaffold.dart';
import 'package:dcu_groups/interfaces/nav_screen.dart';
import 'package:dcu_groups/types/screen_info.dart';
import 'package:flutter/material.dart';

class SettingsScreen extends StatefulWidget implements NavScreen {
  const SettingsScreen({super.key});
  
  @override
  final String title = "Settings";

  static ScreenInfo get info => const ScreenInfo(
    routeName: '/settings',
    navLabel: 'Settings',
    navIcon: Icons.settings,
  );

  @override
  State<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends State<SettingsScreen> {
  @override
  Widget build(BuildContext context) {
    return ResponsiveScaffold(
      title: widget.title,
      body: const Center(child: Text("Settings Content")),
      showFab: false,
    );
  }
}

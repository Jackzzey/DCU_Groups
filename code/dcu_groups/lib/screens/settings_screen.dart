import 'package:dcu_groups/components/responsive_scaffold.dart';
import 'package:flutter/material.dart';

class SettingsScreen extends StatefulWidget {
  final String title = "Settings";
  const SettingsScreen({super.key});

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

import 'package:dcu_groups/components/app_bar.dart';
import 'package:dcu_groups/components/nav_drawer.dart';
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
    return Scaffold(
      appBar: CustomAppBar(title: widget.title),
      drawer: NavDrawer(),
      body: const Placeholder(child: Text("Dashboard Content")),
    );
  }
}

import 'package:dcu_groups/components/responsive_scaffold.dart';
import 'package:flutter/material.dart';

class DashboardScreen extends StatefulWidget {
  const DashboardScreen({super.key});

  final String title = "Dashboard";

  @override
  State<DashboardScreen> createState() => _DashboardScreenState();
}


class _DashboardScreenState extends State<DashboardScreen> {
  @override
  Widget build(BuildContext context) {
    return ResponsiveScaffold(
      title: widget.title,
      body: const Center(child: Text("Dashboard Content")),
      showFab: false,
    );
  }
}

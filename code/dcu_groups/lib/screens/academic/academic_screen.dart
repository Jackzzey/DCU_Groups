import 'package:dcu_groups/components/moodle_sync_card.dart';
import 'package:dcu_groups/components/responsive_scaffold.dart';
import 'package:dcu_groups/screens/interfaces/nav_screen.dart';
import 'package:dcu_groups/screens/types/screen_info.dart';
import 'package:flutter/material.dart';

class AcademicScreen extends StatefulWidget implements NavScreen {
  const AcademicScreen({super.key});

  @override
  final String title = "Academia";

  static ScreenInfo get info => const ScreenInfo(
    routeName: '/academia',
    navLabel: 'Academia',
    navIcon: Icons.school,
  );

  @override
  State<AcademicScreen> createState() => _AcademicScreenState();
}

class _AcademicScreenState extends State<AcademicScreen> {
  @override
  Widget build(BuildContext context) {
    return ResponsiveScaffold(
      title: widget.title,
      body: Center(child: MoodleSyncCard()),
      showFab: false,
    );
  }
}

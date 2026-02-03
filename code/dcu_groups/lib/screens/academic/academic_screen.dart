import 'package:dcu_groups/classes/auth.dart';
import 'package:dcu_groups/components/moodle_sync_card.dart';
import 'package:dcu_groups/components/responsive_scaffold.dart';
import 'package:dcu_groups/screens/interfaces/nav_screen.dart';
import 'package:dcu_groups/screens/types/screen_info.dart';
import 'package:dcu_groups/services/server/server.dart';
import 'package:flutter/material.dart';
import 'package:material_symbols_icons/symbols.dart';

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
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    return ResponsiveScaffold(
      title: widget.title,
      body: Column(
        children: [
          LayoutBuilder(
            builder: (context, constraints) {
              final headerHeight = MediaQuery.of(context).padding.top + 125;
              return SizedBox(
                height: headerHeight,
                child: Container(
                  decoration: BoxDecoration(
                    color: colorScheme.secondaryContainer,
                  ),
                  child: Padding(
                    padding: EdgeInsets.all(headerHeight / 10),
                    child: HeaderSection(),
                  ),
                ),
              );
            },
          ),
          Expanded(child: ActivityExplorer()),
        ],
      ),
      showFab: false,
    );
  }
}

class HeaderSection extends StatelessWidget {
  const HeaderSection({super.key});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    return Row(
      children: [
        AspectRatio(
          aspectRatio: 1,
          child: LayoutBuilder(
            builder: (context, constraints) {
              return Container(
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.all(
                    Radius.circular(constraints.maxHeight / 20),
                  ),
                  color: colorScheme.inversePrimary,
                ),
                child: Padding(
                  padding: EdgeInsets.all(constraints.maxHeight / 10),
                  child: Icon(Symbols.browse),
                ),
              );
            },
          ),
        ),
        Expanded(
          child: LayoutBuilder(
            builder: (context, constraints) {
              return Padding(
                padding: EdgeInsets.all(constraints.maxHeight / 5),
                child: FittedBox(
                  fit: BoxFit.scaleDown,
                  alignment: Alignment.centerLeft,
                  child: Text(
                    "Activites",
                    style: TextStyle(
                      color: colorScheme.onSecondaryContainer,
                      fontSize: 32,
                    ),
                  ),
                ),
              );
            },
          ),
        ),
        Expanded(
          child: Container(
            alignment: Alignment.centerRight,
            child: AspectRatio(aspectRatio: 1, child: MoodleSyncCard()),
          ),
        ),
      ],
    );
  }
}

class ActivityExplorer extends StatefulWidget {
  const ActivityExplorer({super.key});

  @override
  State<ActivityExplorer> createState() => _ActivityExplorerState();
}

class _ActivityExplorerState extends State<ActivityExplorer> {
  @override
  Widget build(BuildContext context) {
    return const Placeholder();
  }
}

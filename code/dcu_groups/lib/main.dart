import 'package:dcu_groups/constants/colors.dart';
import 'package:dcu_groups/routes.dart';
import 'package:dcu_groups/screens/settings/services/settings_storage.dart';
import 'package:flutter/material.dart';

void main() {
  runApp(const DCUGroups());
}

class DCUGroups extends StatefulWidget {
  const DCUGroups({super.key});

  @override
  State<DCUGroups> createState() => _DCUGroupsState();

  static void setTheme(BuildContext context, ThemeData theme) {
    final state = context.findAncestorStateOfType<_DCUGroupsState>();
    state?.setTheme(theme);
  }
}

class _DCUGroupsState extends State<DCUGroups> {
  ThemeData _theme = ThemeData(
    colorScheme: ColorScheme.fromSeed(
      seedColor: const Color.fromARGB(255, 0, 49, 89),
      brightness: Brightness.dark,
    ),
  );

  void setTheme(ThemeData theme) {
    setState(() {
      _theme = theme;
    });
  }

  @override
  void initState() {
    super.initState();
    _loadTheme();
  }

  Future<void> _loadTheme() async {
    final int colorIndex = await SettingsStorage.loadColorIndex();
    assert(colorIndex < themeColors.length);
    setTheme(
      ThemeData(
        colorScheme: ColorScheme.fromSeed(
          seedColor: themeColors[colorIndex],
          brightness: Brightness.dark,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return MaterialApp.router(
      title: 'DCU Groups',
      theme: _theme,
      routerConfig: router,
    );
  }
}

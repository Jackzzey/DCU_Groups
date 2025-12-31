import 'package:dcu_groups/constants/colors.dart';
import 'package:dcu_groups/constants/global_transitions.dart';
import 'package:dcu_groups/router.dart';
import 'package:dcu_groups/screens/settings/services/settings_storage.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
void main() {
  // debugPaintSizeEnabled = true;
  runApp(const DCUGroups());
}

ThemeData themeFromSeed(Color color) {
  return ThemeData(
    colorScheme: ColorScheme.fromSeed(
      seedColor: color,
      brightness: Brightness.dark,
    ),
    pageTransitionsTheme: globalPageTransitions,
  );
}

class DCUGroups extends StatefulWidget {
  const DCUGroups({super.key});

  @override
  State<DCUGroups> createState() => _DCUGroupsState();

  static void setTheme(BuildContext context, ThemeData theme) {
    final state = context.findAncestorStateOfType<_DCUGroupsState>();
    state?.setTheme(theme);
  }

  static void setAnimationsDisabled(
    BuildContext context,
    bool animationsDisabled,
  ) {
    final state = context.findAncestorStateOfType<_DCUGroupsState>();
    state?.setAnimationsDisabled(animationsDisabled);
  }
}

class _DCUGroupsState extends State<DCUGroups> {
  ThemeData _theme = themeFromSeed(const Color.fromARGB(255, 0, 49, 89));
  bool _animationsDisabled = false;

  void setTheme(ThemeData theme) {
    setState(() {
      _theme = theme;
    });
  }

  void setAnimationsDisabled(bool animationsDisabled) {
    setState(() {
      _animationsDisabled = animationsDisabled;
    });
  }

  @override
  void initState() {
    super.initState();
    _loadTheme();
    _loadAnimationsDisabled();
  }

  Future<void> _loadTheme() async {
    final int colorIndex = await SettingsStorage.loadColorIndex();
    assert(colorIndex < themeColors.length);
    setTheme(themeFromSeed(themeColors[colorIndex]));
  }

  Future<void> _loadAnimationsDisabled() async {
    final bool animationsDisabled =
        await SettingsStorage.loadAnimationsDisabled();
    setAnimationsDisabled(animationsDisabled);
  }

  @override
  Widget build(BuildContext context) {
    return MaterialApp.router(
      title: 'DCU Groups',
      theme: _theme,
      routerConfig: router,
      debugShowCheckedModeBanner: false,
      
    );
  }
}

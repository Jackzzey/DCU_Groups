import 'package:dcu_groups/screens/loading.dart';
import 'package:dcu_groups/services/auth/auth.dart';
import 'package:dcu_groups/constants/colors.dart';
import 'package:dcu_groups/constants/global_transitions.dart';
import 'package:dcu_groups/services/router/router.dart';
import 'package:dcu_groups/screens/settings/services/settings_storage.dart';
import 'package:dcu_groups/services/server/connection.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/material.dart';
import 'services/auth/firebase_options.dart';

void main() async {
  // debugPaintSizeEnabled = true;
  WidgetsFlutterBinding.ensureInitialized();

  await Firebase.initializeApp(options: DefaultFirebaseOptions.currentPlatform);
  Auth.authStateChanges.listen((user) {
    debugPrint('Auth state changed: ${user?.email ?? "null"}');
  });
  await ConnectionService.instance.initialize();

  runApp(AppBootstrap());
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

class DCUGroups extends StatelessWidget {
  final ThemeData theme;
  const DCUGroups({super.key, required this.theme});
  @override
  Widget build(BuildContext context) {
    return MaterialApp.router(
      title: 'DCU Groups',
      theme: theme,
      routerConfig: router,
      debugShowCheckedModeBanner: false,
    );
  }
}

class AppBootstrap extends StatefulWidget {
  const AppBootstrap({super.key});

  @override
  State<AppBootstrap> createState() => _AppBootstrapState();
  static void setAnimationsDisabled(
    BuildContext context,
    bool animationsDisabled,
  ) {
    final state = context.findAncestorStateOfType<_AppBootstrapState>();
    state?.setAnimationsDisabled(animationsDisabled);
  }

  static void setTheme(BuildContext context, ThemeData theme) {
    final state = context.findAncestorStateOfType<_AppBootstrapState>();
    state?.setTheme(theme);
  }
}

class _AppBootstrapState extends State<AppBootstrap> {
  ThemeData _theme = themeFromSeed(Colors.blue);
  late Future<void> _initialization;
  bool _animationsDisabled = false;
  @override
  void initState() {
    super.initState();
    _initialization = _initializeApp();
  }

  Future<void> _initializeApp() async {
    await _loadTheme();
    await _loadAnimationsDisabled();
    await Auth.initialize();
  }

  void setTheme(ThemeData newTheme) {
    setState(() {
      _theme = newTheme;
    });
  }

  Future<void> _loadTheme() async {
    final int colorIndex = await SettingsStorage.loadColorIndex();
    assert(colorIndex < themeColors.length);
    setTheme(themeFromSeed(themeColors[colorIndex]));
  }

  void setAnimationsDisabled(bool animationsDisabled) {
    setState(() {
      _animationsDisabled = animationsDisabled;
    });
  }

  Future<void> _loadAnimationsDisabled() async {
    final bool animationsDisabled =
        await SettingsStorage.loadAnimationsDisabled();
    setAnimationsDisabled(animationsDisabled);
  }

  @override
  Widget build(BuildContext context) {
    return FutureBuilder(
      future: _initialization,
      builder: (context, snapshot) {
        if (snapshot.connectionState != ConnectionState.done) {
          return LoadingScreen(theme: _theme);
        }
        return DCUGroups(theme: _theme);
      },
    );
  }
}

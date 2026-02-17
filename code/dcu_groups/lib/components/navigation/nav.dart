import 'package:dcu_groups/screens/discover/discover_screen.dart';
import 'package:dcu_groups/screens/types/screen_info.dart';
import 'package:dcu_groups/screens/barrel.dart';
import 'package:flutter/widgets.dart';
import 'package:go_router/go_router.dart';

class Nav {
  const Nav();
  static final List<ScreenInfo> screens = [
    DashboardScreen.info,
    AcademicScreen.info,
    DiscoverScreen.info,
    FriendsScreen.info,
    SettingsScreen.info,
  ];
  static String getCurrentPath(BuildContext context) {
    return GoRouter.of(context).routeInformationProvider.value.uri.path;
  }

  static int? getSelectedIndex(BuildContext context) {
    int result = Nav.screens.indexWhere(
      (screen) => screen.routeName == Nav.getCurrentPath(context),
    );
    int? index = result >= 0 ? result : null;
    return index;
  }

  static void handleDestinationSelect(
    BuildContext context,
    int index,
    bool pop,
  ) {
    if (pop) Navigator.pop(context);

    final screen = Nav.screens[index];
    assert(screen.routeName.startsWith('/'), 'Route must start with "/"');

    if (Nav.getCurrentPath(context) != screen.routeName) {
      context.go(screen.routeName);
    }
  }
}

import 'package:dcu_groups/types/screen_info.dart';
import 'package:flutter/material.dart';

abstract class NavScreen {
  static String get routeName => '/';
  static ScreenInfo get info => ScreenInfo(
    routeName: '/',
    navLabel: 'Blank',
    navIcon: Icons.window,
  );
}
import 'package:dcu_groups/screens/types/screen_info.dart';
import 'package:flutter/material.dart';

abstract class NavScreen {
  String get title;
  static ScreenInfo get info => ScreenInfo( // cant require this in dart, infuriating
    routeName: '/',
    navLabel: 'Blank',
    navIcon: Icons.window,
  );
}
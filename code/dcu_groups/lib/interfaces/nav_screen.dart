import 'package:flutter/material.dart';

abstract class NavScreen {
  static String get routeName => '/';
  static String get navLabel => '';
  static IconData get navIcon => Icons.help;
}
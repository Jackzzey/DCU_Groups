import 'package:flutter/material.dart';

class ScreenInfo {
  final String routeName;
  final String navLabel;
  final IconData navIcon;

  const ScreenInfo({
    required this.routeName,
    required this.navLabel,
    required this.navIcon,
  });
}
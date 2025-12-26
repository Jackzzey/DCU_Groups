import 'package:flutter/material.dart';
import 'package:dcu_groups/screens/home_screen.dart';

void main() {
  runApp(const DCUGroups());
}

class DCUGroups extends StatelessWidget {
  const DCUGroups({super.key});

  // This widget is the root of your application.
  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'DCU Groups',
      theme: ThemeData(
        colorScheme: ColorScheme.fromSeed(seedColor: const Color.fromARGB(255, 0, 49, 89), brightness: Brightness.dark),
      ),
      home: const DashboardScreen(),
    );
  }
}

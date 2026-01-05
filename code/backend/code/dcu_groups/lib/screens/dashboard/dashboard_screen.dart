import 'package:dcu_groups/components/responsive_scaffold.dart';
import 'package:dcu_groups/screens/interfaces/nav_screen.dart';
import 'package:dcu_groups/screens/dashboard/components/fade_list_view.dart';
import 'package:dcu_groups/screens/dashboard/components/group_card.dart';
import 'package:dcu_groups/screens/dashboard/components/group_card_list_item.dart';
import 'package:dcu_groups/screens/dashboard/components/group_card_portrait.dart';
import 'package:dcu_groups/screens/types/screen_info.dart';
import 'package:flutter/material.dart';

class DashboardScreen extends StatefulWidget implements NavScreen {
  const DashboardScreen({super.key});

  @override
  final String title = "Dashboard";

  static ScreenInfo get info => const ScreenInfo(
    routeName: '/dashboard',
    navLabel: 'Dashboard',
    navIcon: Icons.home,
  );

  @override
  State<DashboardScreen> createState() => _DashboardScreenState();
}

class _DashboardScreenState extends State<DashboardScreen> {
  @override
  Widget build(BuildContext context) {
    return ResponsiveScaffold(
      title: widget.title,
      body: Center(
        child: ListView(
          children: [
            Align(
              alignment: Alignment.topLeft,
              child: LayoutBuilder(
                builder: (context, constraints) {
                  return HorizontalFadeListView(
                    height: 300,
                    children: const [
                      GroupCard(),
                      GroupCardPortrait(),
                      GroupCard(),
                      GroupCardPortrait(),
                      GroupCard(),
                      GroupCardPortrait(),
                      GroupCard(),
                      GroupCardPortrait(),
                      GroupCard(),
                    ],
                  );
                },
              ),
            ),
            Align(
              alignment: Alignment.centerLeft,
              child: LayoutBuilder(
                builder: (context, constraints) {
                  return VerticalFadeListView(
                    width: 300,
                    height: 800,
                    children: const [
                      GroupCardListItem(),
                      GroupCardListItem(),
                      GroupCardListItem(),
                      GroupCardListItem(),
                      GroupCardListItem(),
                      GroupCardListItem(),
                      GroupCardListItem(),
                      GroupCardListItem(),
                      GroupCardListItem(),
                      GroupCardListItem(),
                      GroupCardListItem(),
                      GroupCardListItem(),
                    ],
                  );
                },
              ),
            ),
          ],
        ),
      ),
      showFab: false,
    );
  }
}

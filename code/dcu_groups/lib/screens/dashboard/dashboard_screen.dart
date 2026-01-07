import 'package:dcu_groups/components/responsive_scaffold.dart';
import 'package:dcu_groups/models/group.dart';
import 'package:dcu_groups/screens/interfaces/nav_screen.dart';
import 'package:dcu_groups/screens/dashboard/components/fade_list_view.dart';
import 'package:dcu_groups/screens/dashboard/components/group_cards/group_card_landscape.dart';
import 'package:dcu_groups/screens/dashboard/components/group_cards/group_card_list_item.dart';
import 'package:dcu_groups/screens/dashboard/components/group_cards/group_card_portrait.dart';
import 'package:dcu_groups/screens/types/screen_info.dart';
import 'package:flutter/material.dart';

Widget sectionHeader(BuildContext context, String text) {
  final theme = Theme.of(context);
  return Padding(
    padding: const EdgeInsets.only(left: 16, right: 16, top: 16, bottom: 8),
    child: Text(
      text,
      style: theme.textTheme.titleLarge?.copyWith(
        fontWeight: FontWeight.w600,
        color: theme.colorScheme.onSurface,
      ),
    ),
  );
}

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
      body: Column(
        mainAxisAlignment: MainAxisAlignment.start,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(
            flex: 2,
            child: Column(
              mainAxisAlignment: MainAxisAlignment.start,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                sectionHeader(context, "Groups You Have Made"),
                Expanded(
                  flex: 1,
                  child: Align(
                    alignment: Alignment.topLeft,
                    child: LayoutBuilder(
                      builder: (context, constraints) {
                        return HorizontalFadeListView(
                          height: constraints.maxHeight,
                          padding: const EdgeInsets.symmetric(
                            horizontal: 8,
                            vertical: 4,
                          ),
                          children:  [
                            const GroupCardLandscape(
                              groupId: "1",
                              role: GroupRole.owner,
                            ),
                            const GroupCardLandscape(
                              groupId: "2",
                              role: GroupRole.owner,
                            ),
                            ElevatedButton(onPressed: (){}, child: Text("Create new"))
                          ],
                        );
                      },
                    ),
                  ),
                ),
              ],
            ),
          ),
          Expanded(
            flex: 3,
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(
                  flex: 1,
                  child: Column(
                    children: [
                      sectionHeader(context, "Groups You Have Joined"),
                      Expanded(
                        child: Align(
                          alignment: Alignment.centerLeft,
                          child: LayoutBuilder(
                            builder: (context, constraints) {
                              return VerticalFadeListView(
                                width: constraints.maxWidth,
                                height: constraints.maxHeight,
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 4,
                                  vertical: 4,
                                ),
                                children: const [
                                  GroupCardListItem(
                                    groupId: "1",
                                    role: GroupRole.member,
                                  ),
                                  GroupCardListItem(groupId: "2"),
                                  GroupCardListItem(groupId: "3"),
                                ],
                              );
                            },
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                Expanded(
                  flex: 1,
                  child: Column(
                    children: [
                      sectionHeader(context, "Suggested Groups"),
                      Expanded(
                        child: LayoutBuilder(
                          builder: (context, constraints) {
                            final cardIds = [
                              for (int i = 0; i < 16; i++) i.toString(),
                            ];
                            const minCardWidth = 150.0;

                            final availableWidth = constraints.maxWidth - 16;
                            final crossAxisCount =
                                (availableWidth / minCardWidth).floor().clamp(
                                  1,
                                  cardIds.length,
                                );

                            final itemWidth = availableWidth / crossAxisCount;

                            final grid = Wrap(
                              spacing: 0,
                              runSpacing: 0,
                              alignment: WrapAlignment.start,
                              children: [
                                for (var id in cardIds)
                                  SizedBox(
                                    width: itemWidth,
                                    child: GroupCardPortrait(
                                      groupId: id,
                                      role: GroupRole.member,
                                    ),
                                  ),
                              ],
                            );

                            return VerticalFadeListView(
                              width: constraints.maxWidth,
                              height: constraints.maxHeight,
                              padding: const EdgeInsets.symmetric(
                                horizontal: 8,
                                vertical: 4,
                              ),
                              children: [grid],
                            );
                          },
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ],
      ),

      showFab: false,
    );
  }
}

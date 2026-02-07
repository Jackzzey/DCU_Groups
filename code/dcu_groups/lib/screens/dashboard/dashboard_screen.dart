import 'package:dcu_groups/components/responsive_scaffold.dart';
import 'package:dcu_groups/services/auth/auth.dart';
import 'package:dcu_groups/services/db/models/group.dart';
import 'package:dcu_groups/screens/interfaces/nav_screen.dart';
import 'package:dcu_groups/screens/dashboard/components/fade_list_view.dart';
import 'package:dcu_groups/screens/dashboard/components/group_cards/group_card_landscape.dart';
import 'package:dcu_groups/screens/dashboard/components/group_cards/group_card_list_item.dart';
import 'package:dcu_groups/screens/dashboard/components/group_cards/group_card_portrait.dart';
import 'package:dcu_groups/screens/types/screen_info.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:dcu_groups/services/db/db.dart';
import 'dart:developer' as dev;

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
  late Future<List<Group>> _leadingGroupsFuture;
  late Future<List<Group>> _joinedGroupsFuture;
  late Future<List<Group>> _suggestedGroupsFuture;

  @override
  void initState() {
    super.initState();
    _loadGroups();
    Auth.serverUserNotifier.addListener(_onUserChanged);
  }

  void _loadGroups() {
    _leadingGroupsFuture = GroupDatabase.instance.getOwnedGroups();
    _joinedGroupsFuture = GroupDatabase.instance.getJoinedGroups();
    _suggestedGroupsFuture = GroupDatabase.instance.getSuggestedGroups();
    dev.log("Groups loaded.", name: "DashboardScreen:_loadGroups");
    setState(() {});
  }

  void _onUserChanged() {
    dev.log("Auth notifier triggered.", name: "DashboardScreen:_onUserChanged");
    _loadGroups();
  }

  @override
  void dispose() {
    Auth.serverUserNotifier.removeListener(_onUserChanged);
    super.dispose();
  }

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
                  child: Align(
                    alignment: Alignment.topLeft,
                    child: LayoutBuilder(
                      builder: (context, constraints) {
                        return FutureBuilder<List<Group>>(
                          future: _leadingGroupsFuture,
                          builder: (context, snapshot) {
                            if (snapshot.connectionState ==
                                ConnectionState.waiting) {
                              return const Center(
                                child: CircularProgressIndicator(),
                              );
                            }

                            final groups = snapshot.data ?? [];

                            return HorizontalFadeListView(
                              height: constraints.maxHeight,
                              padding: const EdgeInsets.symmetric(
                                horizontal: 8,
                                vertical: 4,
                              ),
                              children: [
                                ...groups.map(
                                  (group) => GroupCardLandscape(group: group),
                                ),
                                Padding(
                                  padding: const EdgeInsets.all(8.0),
                                  child: Center(
                                    child: FilledButton.tonalIcon(
                                      onPressed: () => GoRouter.of(
                                        context,
                                      ).go("/group/setup"),
                                      icon: const Icon(Icons.add),
                                      label: const Text("Create new"),
                                    ),
                                  ),
                                ),
                              ],
                            );
                          },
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
                              return FutureBuilder<List<Group>>(
                                future: _joinedGroupsFuture,
                                builder: (context, snapshot) {
                                  if (snapshot.connectionState ==
                                      ConnectionState.waiting) {
                                    return const Center(
                                      child: CircularProgressIndicator(),
                                    );
                                  }

                                  final groups = snapshot.data ?? [];

                                  return VerticalFadeListView(
                                    width: constraints.maxWidth,
                                    height: constraints.maxHeight,
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 4,
                                      vertical: 4,
                                    ),
                                    children: groups
                                        .map(
                                          (group) =>
                                              GroupCardListItem(group: group),
                                        )
                                        .toList(),
                                  );
                                },
                              );
                            },
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                Expanded(
                  flex: 2,
                  child: Column(
                    children: [
                      sectionHeader(context, "Suggested Groups"),
                      Expanded(
                        child: LayoutBuilder(
                          builder: (context, constraints) {
                            return FutureBuilder<List<Group>>(
                              future: _suggestedGroupsFuture,
                              builder: (context, snapshot) {
                                if (snapshot.connectionState ==
                                    ConnectionState.waiting) {
                                  return const Center(
                                    child: CircularProgressIndicator(),
                                  );
                                }

                                final groups = snapshot.data ?? [];

                                return VerticalFadeListView(
                                  width: constraints.maxWidth,
                                  height: constraints.maxHeight,
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 8,
                                    vertical: 4,
                                  ),
                                  children: [
                                    Wrap(
                                      spacing: 8,
                                      runSpacing: 8,
                                      alignment: WrapAlignment.start,
                                      children: groups
                                          .map(
                                            (group) => SizedBox(
                                              width: 150,
                                              child: GroupCardPortrait(
                                                group: group,
                                              ),
                                            ),
                                          )
                                          .toList(),
                                    ),
                                  ],
                                );
                              },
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

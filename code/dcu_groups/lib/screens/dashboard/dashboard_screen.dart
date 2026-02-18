import 'package:dcu_groups/components/responsive_scaffold.dart';
import 'package:dcu_groups/services/auth/auth.dart';
import 'package:dcu_groups/services/db/models/models.dart';
import 'package:dcu_groups/services/db/db_group.dart';
import 'package:dcu_groups/screens/interfaces/nav_screen.dart';
import 'package:dcu_groups/screens/dashboard/components/fade_list_view.dart';
import 'package:dcu_groups/components/group_cards/group_card_landscape.dart';
import 'package:dcu_groups/components/group_cards/group_card_list_item.dart';
import 'package:dcu_groups/components/group_cards/group_card_portrait.dart';
import 'package:dcu_groups/screens/types/screen_info.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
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

Widget emptyState(
  BuildContext context, {
  required IconData icon,
  required String title,
  required String message,
  Widget? action,
}) {
  final theme = Theme.of(context);
  final colorScheme = theme.colorScheme;

  return Center(
    child: Padding(
      padding: const EdgeInsets.all(24),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(icon, size: 64, color: colorScheme.primary.withAlpha(180)),
          const SizedBox(height: 16),
          Text(
            title,
            style: theme.textTheme.titleLarge?.copyWith(
              fontWeight: FontWeight.bold,
              color: colorScheme.onSurface,
            ),
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: 8),
          Text(
            message,
            style: theme.textTheme.bodyMedium?.copyWith(
              color: colorScheme.onSurfaceVariant,
            ),
            textAlign: TextAlign.center,
          ),
          if (action != null) ...[const SizedBox(height: 24), action],
        ],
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

  Widget _buildOwnedGroupsSection(BuildContext context) {
    return Column(
      mainAxisAlignment: MainAxisAlignment.start,
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        sectionHeader(context, "Groups You Have Made"),
        Expanded(
          child: Align(
            alignment: Alignment.topLeft,
            child: LayoutBuilder(
              builder: (context, constraints) {
                final isMobile = MediaQuery.of(context).size.width < 600;
                final maxButtonHeight = isMobile
                    ? constraints.maxHeight * (2 / 3)
                    : constraints.maxHeight * 0.5;

                return FutureBuilder<List<Group>>(
                  future: _leadingGroupsFuture,
                  builder: (context, snapshot) {
                    if (snapshot.connectionState == ConnectionState.waiting) {
                      return const Center(child: CircularProgressIndicator());
                    }

                    if (snapshot.hasError) {
                      return emptyState(
                        context,
                        icon: Icons.error_outline,
                        title: "Could not load groups",
                        message: "Pull to refresh or try again later.",
                        action: FilledButton.icon(
                          onPressed: _loadGroups,
                          icon: const Icon(Icons.refresh),
                          label: const Text("Retry"),
                        ),
                      );
                    }

                    final groups = snapshot.data ?? [];

                    if (groups.isEmpty) {
                      return emptyState(
                        context,
                        icon: Icons.group_add,
                        title: "No groups yet!",
                        message:
                            "Create your first group to get started and connect with others.",
                        action: FilledButton.icon(
                          onPressed: () =>
                              GoRouter.of(context).go("/group/setup"),
                          icon: const Icon(Icons.add),
                          label: const Text("Create Group"),
                        ),
                      );
                    }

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
                            child: ConstrainedBox(
                              constraints: BoxConstraints(
                                maxHeight: maxButtonHeight,
                                maxWidth: maxButtonHeight,
                              ),
                              child: AspectRatio(
                                aspectRatio: 1,
                                child: FilledButton.tonal(
                                  onPressed: () =>
                                      GoRouter.of(context).go("/group/setup"),
                                  style: FilledButton.styleFrom(
                                    shape: RoundedRectangleBorder(
                                      borderRadius: BorderRadius.circular(16),
                                    ),
                                  ),
                                  child: FittedBox(
                                    fit: BoxFit.scaleDown,
                                    child: Column(
                                      mainAxisAlignment:
                                          MainAxisAlignment.center,
                                      children: [
                                        const Icon(Icons.add),
                                        const SizedBox(height: 4),
                                        const Text("Create New"),
                                      ],
                                    ),
                                  ),
                                ),
                              ),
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
    );
  }

  Widget _buildJoinedGroupsSection(BuildContext context) {
    return Column(
      mainAxisAlignment: MainAxisAlignment.start,
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        sectionHeader(context, "Groups You Have Joined"),
        Expanded(
          child: LayoutBuilder(
            builder: (context, constraints) {
              return FutureBuilder<List<Group>>(
                future: _joinedGroupsFuture,
                builder: (context, snapshot) {
                  if (snapshot.connectionState == ConnectionState.waiting) {
                    return const Center(child: CircularProgressIndicator());
                  }

                  if (snapshot.hasError) {
                    return emptyState(
                      context,
                      icon: Icons.error_outline,
                      title: "Could not load groups",
                      message: "Pull to refresh or try again later.",
                      action: FilledButton.icon(
                        onPressed: _loadGroups,
                        icon: const Icon(Icons.refresh),
                        label: const Text("Retry"),
                      ),
                    );
                  }

                  final groups = snapshot.data ?? [];

                  if (groups.isEmpty) {
                    return emptyState(
                      context,
                      icon: Icons.people_outline,
                      title: "No joined groups",
                      message:
                          "Explore and join groups to connect with others who share your interests!",
                      action: FilledButton.icon(
                        onPressed: () => GoRouter.of(context).go("/discover"),
                        icon: const Icon(Icons.explore),
                        label: const Text("Discover Groups"),
                      ),
                    );
                  }

                  return VerticalFadeListView(
                    width: constraints.maxWidth,
                    height: constraints.maxHeight,
                    padding: const EdgeInsets.symmetric(
                      horizontal: 4,
                      vertical: 4,
                    ),
                    children: groups
                        .map((group) => GroupCardListItem(group: group))
                        .toList(),
                  );
                },
              );
            },
          ),
        ),
      ],
    );
  }

  Widget _buildSuggestedGroupsSection(BuildContext context) {
    return Column(
      mainAxisAlignment: MainAxisAlignment.start,
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        sectionHeader(context, "Suggested Groups"),
        Expanded(
          child: LayoutBuilder(
            builder: (context, constraints) {
              return FutureBuilder<List<Group>>(
                future: _suggestedGroupsFuture,
                builder: (context, snapshot) {
                  if (snapshot.connectionState == ConnectionState.waiting) {
                    return const Center(child: CircularProgressIndicator());
                  }

                  if (snapshot.hasError) {
                    return emptyState(
                      context,
                      icon: Icons.error_outline,
                      title: "Could not load suggestions",
                      message: "Pull to refresh or try again later.",
                      action: FilledButton.icon(
                        onPressed: _loadGroups,
                        icon: const Icon(Icons.refresh),
                        label: const Text("Retry"),
                      ),
                    );
                  }

                  final groups = snapshot.data ?? [];

                  if (groups.isEmpty) {
                    return emptyState(
                      context,
                      icon: Icons.explore_outlined,
                      title: "No suggestions yet",
                      message:
                          "Check back later for group suggestions, or explore all groups to find ones you like!",
                      action: FilledButton.icon(
                        onPressed: () => GoRouter.of(context).go("/discover"),
                        icon: const Icon(Icons.search),
                        label: const Text("Explore All Groups"),
                      ),
                    );
                  }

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
                                child: GroupCardPortrait(group: group),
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
    );
  }

  Widget _buildLandscapeLayout(BuildContext context) {
    return Column(
      mainAxisAlignment: MainAxisAlignment.start,
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Expanded(flex: 2, child: _buildOwnedGroupsSection(context)),
        Expanded(
          flex: 3,
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(flex: 1, child: _buildJoinedGroupsSection(context)),
              Expanded(flex: 2, child: _buildSuggestedGroupsSection(context)),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildPortraitLayout(BuildContext context) {
    final screenHeight = MediaQuery.of(context).size.height;

    return SingleChildScrollView(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.start,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            height: screenHeight * 0.35,
            child: _buildOwnedGroupsSection(context),
          ),
          SizedBox(
            height: screenHeight * 0.45,
            child: _buildJoinedGroupsSection(context),
          ),
          SizedBox(
            height: screenHeight * 0.35,
            child: _buildSuggestedGroupsSection(context),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return ResponsiveScaffold(
      title: widget.title,
      body: LayoutBuilder(
        builder: (context, constraints) {
          final isLandscape = constraints.maxWidth > constraints.maxHeight;

          return isLandscape
              ? _buildLandscapeLayout(context)
              : _buildPortraitLayout(context);
        },
      ),
      showFab: false,
    );
  }
}
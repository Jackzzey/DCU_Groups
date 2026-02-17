import 'dart:developer' as dev;
import 'package:dcu_groups/screens/dashboard/components/fade_list_view.dart';
import 'package:dcu_groups/services/auth/auth.dart';
import 'package:dcu_groups/services/moodle_integration/moodle_result.dart';
import 'package:flutter/material.dart';
import 'package:dcu_groups/services/moodle_integration/moodle_db.dart';
import 'package:dcu_groups/services/db/models/models.dart';
import 'package:dcu_groups/components/group_cards/group_card_list_item.dart';

class UserGroupsPage extends StatefulWidget {
  final int courseId;
  final int assignmentId;

  const UserGroupsPage({
    super.key,
    required this.courseId,
    required this.assignmentId,
  });

  @override
  State<UserGroupsPage> createState() => _UserGroupsPageState();
}

class _UserGroupsPageState extends State<UserGroupsPage>
    with SingleTickerProviderStateMixin {
  late TabController _tabController;
  late Future<MoodleResult<List<Map<String, dynamic>>>> _availableGroupsFuture;
  late Future<MoodleResult<List<Map<String, dynamic>>>> _friendsGroupsFuture;
  late Future<MoodleResult<Map<String, dynamic>>> _assignmentFuture;
  late Future<MoodleResult<Map<String, dynamic>>> _groupingFuture;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 2, vsync: this);
    _fetchAssignment();
    _fetchGrouping();
    _fetchAvailableGroups();
    _fetchFriendsGroups();
    Auth.serverUserNotifier.addListener(_onUserChanged);
  }

  void _onUserChanged() {
    _fetchAssignment();
    _fetchGrouping();
    _fetchAvailableGroups();
    _fetchFriendsGroups();
  }

  @override
  void dispose() {
    _tabController.dispose();
    Auth.serverUserNotifier.removeListener(_onUserChanged);
    super.dispose();
  }

  void _fetchAssignment() {
    setState(() {
      _assignmentFuture = MoodleDatabase.getUserCourseAssignment(
        courseId: widget.courseId,
        assignmentId: widget.assignmentId,
      );
    });
  }

  void _fetchGrouping() {
    setState(() {
      _groupingFuture = MoodleDatabase.getGroupingByAssignment(
        assignmentId: widget.assignmentId,
      );
    });
  }

  void _fetchAvailableGroups() {
    setState(() {
      _availableGroupsFuture = MoodleDatabase.createOrFetchServerGroups(
        courseId: widget.courseId,
        assignmentId: widget.assignmentId,
      );
    });
  }

  void _fetchFriendsGroups() {
    setState(() {
      _friendsGroupsFuture = MoodleDatabase.createOrFetchServerGroups(
        courseId: widget.courseId,
        assignmentId: widget.assignmentId,
      );
    });
  }

  void _createGroup() {
    dev.log('Create group tapped', name: 'UserGroupsPage');
  }

  void _smartAssign() async {
    await _assignToGroup('simple');
  }

  void _randomAssign() async {
    await _assignToGroup('random');
  }

  Future<void> _assignToGroup(String algorithm) async {
  final groupingResult = await _groupingFuture;

  if (!groupingResult.ok || groupingResult.data == null) {
    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('No grouping found for this assignment'),
          backgroundColor: Colors.red,
        ),
      );
    }
    return;
  }

  final groupingId = groupingResult.data!['grouping_id'];
  if (groupingId == null) {
    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Invalid grouping ID'),
          backgroundColor: Colors.red,
        ),
      );
    }
    return;
  }

  if (mounted) {
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (context) => Center(
        child: Card(
          child: Padding(
            padding: const EdgeInsets.all(24.0),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const CircularProgressIndicator(),
                const SizedBox(height: 16),
                Text(
                  algorithm == 'random'
                      ? 'Finding random group...'
                      : 'Finding best group...',
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  try {
    var result = await MoodleDatabase.autoAssignUserToGroup(
      groupingId: groupingId,
      algorithm: algorithm,
      forceReassign: false,
    );

    if (!result.ok &&
        result.error != null &&
        result.error!.contains('already in group')) {
      if (mounted) {
        Navigator.of(context).pop();

        final shouldReassign = await showDialog<bool>(
          context: context,
          builder: (context) => AlertDialog(
            title: const Text('Already in a Group'),
            content: const Text(
              'You are already in a group. Do you want to leave your current group and join a new one?',
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.of(context).pop(false),
                child: const Text('Cancel'),
              ),
              TextButton(
                onPressed: () => Navigator.of(context).pop(true),
                child: const Text('Reassign'),
              ),
            ],
          ),
        );

        if (shouldReassign == true) {
          if (mounted) {
            showDialog(
              context: context,
              barrierDismissible: false,
              builder: (context) => Center(
                child: Card(
                  child: Padding(
                    padding: const EdgeInsets.all(24.0),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const CircularProgressIndicator(),
                        const SizedBox(height: 16),
                        Text(
                          algorithm == 'random'
                              ? 'Reassigning to random group...'
                              : 'Reassigning to best group...',
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            );
          }

          result = await MoodleDatabase.autoAssignUserToGroup(
            groupingId: groupingId,
            algorithm: algorithm,
            forceReassign: true,
          );

          if (mounted) {
            Navigator.of(context).pop();

            if (result.ok && result.data != null) {
              final groupName = result.data!['group_name'] ?? 'Unknown';

              ScaffoldMessenger.of(context).showSnackBar(
                SnackBar(
                  content: Text('Successfully joined $groupName!'),
                  backgroundColor: Colors.green,
                  duration: const Duration(seconds: 3),
                ),
              );

              _fetchAvailableGroups();
              _fetchFriendsGroups();
            } else {
              ScaffoldMessenger.of(context).showSnackBar(
                SnackBar(
                  content: Text('Failed to join group: ${result.error}'),
                  backgroundColor: Colors.red,
                  duration: const Duration(seconds: 3),
                ),
              );
            }
          }
        }
      }
      return;
    }

    if (mounted) {
      Navigator.of(context).pop();

      if (result.ok && result.data != null) {
        final groupName = result.data!['group_name'] ?? 'Unknown';

        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Successfully joined $groupName!'),
            backgroundColor: Colors.green,
            duration: const Duration(seconds: 3),
          ),
        );

        _fetchAvailableGroups();
        _fetchFriendsGroups();
      } else {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Failed to join group: ${result.error}'),
            backgroundColor: Colors.red,
            duration: const Duration(seconds: 3),
          ),
        );
      }
    }
  } catch (e) {
    dev.log('Error in assign: $e', name: 'UserGroupsPage');
    if (mounted) {
      Navigator.of(context).pop();
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Error: $e'), backgroundColor: Colors.red),
      );
    }
  }
}

  Widget _buildHeader(MoodleResult<Map<String, dynamic>>? assignmentResult) {
    final colorScheme = Theme.of(context).colorScheme;
    final assignment = assignmentResult?.data;
    final bool hasError = assignmentResult != null && !assignmentResult.ok;
    final bool isLoading = assignmentResult == null;

    Widget imageWidget;
    if (isLoading) {
      imageWidget = Container(
        width: 80,
        height: 80,
        color: colorScheme.primary.withAlpha(77),
        child: const Center(
          child: SizedBox(
            width: 24,
            height: 24,
            child: CircularProgressIndicator(strokeWidth: 2),
          ),
        ),
      );
    } else if (hasError) {
      imageWidget = Container(
        width: 80,
        height: 80,
        color: colorScheme.error.withAlpha(77),
        child: Icon(Icons.error_outline, color: colorScheme.error),
      );
    } else {
      imageWidget = Image.network(
        assignment?['courseimage'] ?? '',
        width: 80,
        height: 80,
        fit: BoxFit.cover,
        errorBuilder: (_, _, _) => Container(
          width: 80,
          height: 80,
          color: colorScheme.primary.withAlpha(77),
          child: Icon(Icons.school, color: colorScheme.primary),
        ),
      );
    }

    return Hero(
      tag:
          "/course/${widget.courseId}/assignment/${widget.assignmentId}/user-groups",
      child: Material(
        color: Colors.transparent,
        child: Container(
          width: double.infinity,
          padding: const EdgeInsets.symmetric(vertical: 16),
          decoration: BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.bottomLeft,
              end: Alignment.topRight,
              colors: [
                colorScheme.inversePrimary.withAlpha(90),
                colorScheme.inversePrimary.withAlpha(160),
              ],
            ),
          ),
          child: SafeArea(
            bottom: false,
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.center,
              children: [
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 12),
                  child: IconButton(
                    icon: const Icon(Icons.arrow_back),
                    color: colorScheme.primary,
                    onPressed: () => Navigator.of(context).pop(),
                  ),
                ),
                ClipRRect(
                  borderRadius: BorderRadius.circular(12),
                  child: imageWidget,
                ),
                const SizedBox(width: 16),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        hasError
                            ? 'Failed to load'
                            : assignment?['name'] ?? 'Loading...',
                        style: TextStyle(
                          fontSize: 20,
                          fontWeight: FontWeight.bold,
                          color: hasError
                              ? colorScheme.error
                              : colorScheme.onSurface,
                        ),
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                      ),
                      const SizedBox(height: 4),
                      Text(
                        'Join a Group',
                        style: TextStyle(
                          fontSize: 14,
                          color: colorScheme.onSurface.withAlpha(179),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 16),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildActionButtons() {
    final colorScheme = Theme.of(context).colorScheme;

    return Padding(
      padding: const EdgeInsets.all(16.0),
      child: Column(
        children: [
          Row(
            children: [
              Expanded(
                child: OutlinedButton.icon(
                  onPressed: _smartAssign,
                  icon: const Icon(Icons.auto_awesome),
                  label: const Text('Smart Assign'),
                  style: OutlinedButton.styleFrom(
                    padding: const EdgeInsets.symmetric(vertical: 12),
                  ),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: OutlinedButton.icon(
                  onPressed: _randomAssign,
                  icon: const Icon(Icons.shuffle),
                  label: const Text('Random Assign'),
                  style: OutlinedButton.styleFrom(
                    padding: const EdgeInsets.symmetric(vertical: 12),
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildGroupsList(List<Map<String, dynamic>> groups) {
    if (groups.isEmpty) {
      return const Center(child: Text('No groups available'));
    }

    return LayoutBuilder(
      builder: (context, constraints) {
        return VerticalFadeListView(
          width: constraints.maxWidth > 600
              ? constraints.maxWidth / 2
              : constraints.maxWidth,
          children: groups
              .map(
                (groupData) =>
                    GroupCardListItem(group: Group.fromJson(groupData)),
              )
              .toList(),
        );
      },
    );
  }

  Widget _buildAvailableGroupsTab() {
    return FutureBuilder<MoodleResult<List<Map<String, dynamic>>>>(
      future: _availableGroupsFuture,
      builder: (context, snapshot) {
        if (snapshot.connectionState != ConnectionState.done) {
          return const Center(child: CircularProgressIndicator());
        }

        if (snapshot.hasError) {
          dev.log(
            'Error fetching groups: ${snapshot.error}',
            name: 'UserGroupsPage',
          );
          return const Center(child: Text('Error loading groups'));
        }

        final groups = snapshot.data?.data ?? [];

        return Column(
          children: [
            Expanded(
              child: Padding(
                padding: const EdgeInsets.symmetric(vertical: 12),
                child: _buildGroupsList(groups),
              ),
            ),
            const Divider(),
            _buildActionButtons(),
          ],
        );
      },
    );
  }

  Widget _buildFriendsGroupsTab() {
    return FutureBuilder<MoodleResult<List<Map<String, dynamic>>>>(
      future: _friendsGroupsFuture,
      builder: (context, snapshot) {
        if (snapshot.connectionState != ConnectionState.done) {
          return const Center(child: CircularProgressIndicator());
        }

        if (snapshot.hasError) {
          dev.log(
            'Error fetching friends groups: ${snapshot.error}',
            name: 'UserGroupsPage',
          );
          return const Center(child: Text('Error loading friends groups'));
        }

        final groups = snapshot.data?.data ?? [];

        if (groups.isEmpty) {
          return const Center(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(Icons.people_outline, size: 64, color: Colors.grey),
                SizedBox(height: 16),
                Text(
                  'No friends in groups yet',
                  style: TextStyle(color: Colors.grey),
                ),
              ],
            ),
          );
        }

        return Padding(
          padding: const EdgeInsets.symmetric(vertical: 12),
          child: _buildGroupsList(groups),
        );
      },
    );
  }

  Future<void> _pushToMoodle() async {
    try {
      final groupingResult = await _groupingFuture;

      if (!groupingResult.ok || groupingResult.data == null) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('No grouping found for this assignment'),
              backgroundColor: Colors.red,
            ),
          );
        }
        return;
      }

      final groupingId = groupingResult.data!['grouping_id'];
      if (groupingId == null) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('Invalid grouping ID'),
              backgroundColor: Colors.red,
            ),
          );
        }
        return;
      }

      if (mounted) {
        showDialog(
          context: context,
          barrierDismissible: false,
          builder: (context) => const Center(
            child: Card(
              child: Padding(
                padding: EdgeInsets.all(24.0),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    CircularProgressIndicator(),
                    SizedBox(height: 16),
                    Text('Pushing groups to Moodle...'),
                  ],
                ),
              ),
            ),
          ),
        );
      }

      final result = await MoodleDatabase.pushGroupingToMoodle(
        groupingId: groupingId,
        assignmentId: widget.assignmentId,
      );

      if (mounted) {
        Navigator.of(context).pop();

        if (result.ok && result.data != null) {
          final groupsSynced = result.data!['groups_synced'] ?? 0;
          final membersSynced = result.data!['members_synced'] ?? 0;

          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text(
                'Successfully pushed $groupsSynced groups with $membersSynced members to Moodle!',
              ),
              backgroundColor: Colors.green,
              duration: const Duration(seconds: 4),
            ),
          );

          _fetchAvailableGroups();
          _fetchFriendsGroups();
        } else {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text('Failed to push to Moodle: ${result.error}'),
              backgroundColor: Colors.red,
              duration: const Duration(seconds: 4),
            ),
          );
        }
      }
    } catch (e) {
      dev.log('Error pushing to Moodle: $e', name: 'UserGroupsPage');
      if (mounted) {
        Navigator.of(context).pop();
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Error: $e'), backgroundColor: Colors.red),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;

    return Scaffold(
      body: Column(
        children: [
          FutureBuilder<MoodleResult<Map<String, dynamic>>>(
            future: _assignmentFuture,
            builder: (context, snapshot) {
              return _buildHeader(snapshot.data);
            },
          ),
          Container(
            color: colorScheme.surface,
            child: TabBar(
              controller: _tabController,
              tabs: const [
                Tab(icon: Icon(Icons.grid_view), text: 'Available Groups'),
                Tab(
                  icon: Icon(Icons.people),
                  text: 'Groups Friends Have Joined',
                ),
              ],
            ),
          ),
          Expanded(
            child: TabBarView(
              controller: _tabController,
              children: [_buildAvailableGroupsTab(), _buildFriendsGroupsTab()],
            ),
          ),
        ],
      ),
      floatingActionButton: FutureBuilder<MoodleResult<Map<String, dynamic>>>(
        future: _assignmentFuture,
        builder: (context, snapshot) {
          final assignment = snapshot.data?.data;
          final isTeacher = assignment?['is_teacher'] == true;

          if (!isTeacher) return const SizedBox.shrink();

          return FloatingActionButton.extended(
            onPressed: _pushToMoodle,
            icon: const Icon(Icons.cloud_upload),
            label: const Text('Push to Moodle'),
            backgroundColor: colorScheme.primary,
          );
        },
      ),
    );
  }
}

import 'dart:developer' as dev;
import 'package:dcu_groups/screens/dashboard/components/fade_list_view.dart';
import 'package:dcu_groups/services/auth/auth.dart';
import 'package:dcu_groups/services/moodle_integration/moodle_result.dart';
import 'package:flutter/material.dart';
import 'package:dcu_groups/services/moodle_integration/moodle_integration.dart';
import 'package:dcu_groups/services/db/models/group.dart';
import 'package:dcu_groups/screens/dashboard/components/group_cards/group_card_list_item.dart';
import 'package:go_router/go_router.dart';
import 'package:dcu_groups/screens/dashboard/components/fade_list_view.dart';
import 'package:dcu_groups/screens/dashboard/components/group_cards/group_card_landscape.dart';
import 'package:dcu_groups/screens/dashboard/components/group_cards/group_card_list_item.dart';
import 'package:dcu_groups/screens/dashboard/components/group_cards/group_card_portrait.dart';

class ActivityScreen extends StatefulWidget {
  final int courseId;
  final int assignmentId;

  const ActivityScreen({
    super.key,
    required this.courseId,
    required this.assignmentId,
  });

  @override
  State<ActivityScreen> createState() => _ActivityScreenState();
}

class _ActivityScreenState extends State<ActivityScreen> {
  late Future<MoodleResult<Map<String, dynamic>>> _assignmentFuture;
  late Future<MoodleResult<List<Map<String, dynamic>>>> _groupsFuture;

  @override
  void initState() {
    super.initState();
    _fetchAssignment();
    _fetchGroups();
    Auth.serverUserNotifier.addListener(_onUserChanged);
  }

  void _onUserChanged() {
    _fetchAssignment();
    _fetchGroups();
  }

  @override
  void dispose() {
    Auth.serverUserNotifier.removeListener(_onUserChanged);
    super.dispose();
  }

  void _fetchAssignment() {
    setState(() {
      _assignmentFuture = MoodleIntegration.getUserCourseAssignment(
        courseId: widget.courseId,
        assignmentId: widget.assignmentId,
      );
    });
  }

  void _fetchGroups() {
    setState(() {
      _groupsFuture = MoodleIntegration.getAssignmentGroups(
        courseId: widget.courseId,
        assignmentId: widget.assignmentId,
      );
    });
  }

  Widget _buildHeader(MoodleResult<Map<String, dynamic>>? assignmentResult) {
    final colorScheme = Theme.of(context).colorScheme;
    final isLoading = assignmentResult == null;
    if (assignmentResult != null && !assignmentResult.ok) {
      dev.log(
        "Failed to load assignment: ${assignmentResult.error}",
        name: "_buildHeader",
      );
      return Center(
        child: Text(
          'Failed to load assignment',
          textAlign: TextAlign.center,
          style: TextStyle(color: colorScheme.error),
        ),
      );
    }
    if (assignmentResult == null) {
      return Center(child: CircularProgressIndicator());
    }
    final assignment = assignmentResult.data;
    if (assignment == null || assignment.isEmpty) {
      return const Center(child: Text('Assignment not found found.'));
    }
    return Hero(
      tag: "assignment-${widget.assignmentId}",
      child: Material(
        color: Colors.transparent,
        child: Container(
          width: double.infinity,
          padding: const EdgeInsets.all(16),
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
                IconButton(
                  icon: const Icon(Icons.arrow_back),
                  color: colorScheme.primary,
                  onPressed: () => Navigator.of(context).pop(),
                ),
                const SizedBox(width: 8),
                ClipRRect(
                  borderRadius: BorderRadius.circular(12),
                  child: Image.network(
                    assignment['courseimage'] ?? '',
                    width: 80,
                    height: 80,
                    fit: BoxFit.cover,
                    errorBuilder: (_, _, _) => Container(
                      width: 80,
                      height: 80,
                      color: colorScheme.primary.withAlpha(77),
                      child: Icon(Icons.school, color: colorScheme.primary),
                    ),
                  ),
                ),
                const SizedBox(width: 16),
                Expanded(
                  child: Text(
                    assignment['name'] ?? 'Loading...',
                    style: TextStyle(
                      fontSize: 20,
                      fontWeight: FontWeight.bold,
                      color: colorScheme.onSurface,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildDetails(Map<String, dynamic> assignment) {
    final colorScheme = Theme.of(context).colorScheme;

    return Padding(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Assignment Details',
            style: TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.bold,
              color: colorScheme.onSurface,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            'Due Date: ${DateTime.fromMillisecondsSinceEpoch((assignment['duedate'] ?? 0) * 1000)}',
            style: TextStyle(
              fontSize: 14,
              color: colorScheme.onSurface.withAlpha(204),
            ),
          ),
          Text(
            'Grade: ${assignment['grade'] ?? 'N/A'}',
            style: TextStyle(
              fontSize: 14,
              color: colorScheme.onSurface.withAlpha(204),
            ),
          ),
          if (assignment['intro'] != null && assignment['intro'].isNotEmpty)
            Padding(
              padding: const EdgeInsets.only(top: 8),
              child: Text(
                assignment['intro'],
                style: TextStyle(
                  fontSize: 14,
                  color: colorScheme.onSurface.withAlpha(179),
                ),
              ),
            ),
        ],
      ),
    );
  }

  Widget _buildAttachments(List<dynamic>? files) {
    if (files == null || files.isEmpty) {
      return const Padding(
        padding: EdgeInsets.all(16),
        child: Text('No attachments.'),
      );
    }

    return ListView.separated(
      padding: const EdgeInsets.all(16),
      itemCount: files.length,
      separatorBuilder: (_, __) => const SizedBox(height: 8),
      itemBuilder: (context, index) {
        final file = files[index];
        return ListTile(
          leading: const Icon(Icons.insert_drive_file),
          title: Text(file['filename'] ?? 'Unknown file'),
          subtitle: Text(file['mimetype'] ?? ''),
          onTap: () {},
        );
      },
    );
  }

  Widget _buildGroups(List<dynamic> groups) {
    if (groups.isEmpty) {
      return const Center(child: Text('No groups found'));
    }
    return ListView.separated(
      itemCount: groups.length,
      separatorBuilder: (_, __) => const Divider(),
      itemBuilder: (context, index) {
        final group = groups[index] as Map<String, dynamic>;
        final groupName = group['name'] ?? 'Unnamed group';
        final groupId = group['id'] ?? '';

        return ListTile(
          title: Text(groupName),
          subtitle: Text('Group ID: $groupId'),
          leading: const Icon(Icons.group),
          onTap: () {
            // Optional: navigate to group details
            dev.log('Tapped on group $groupName (ID: $groupId)');
          },
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          FutureBuilder<MoodleResult<Map<String, dynamic>>>(
            future: _assignmentFuture,
            builder: (context, snapshot) {
              return _buildHeader(snapshot.data);
            },
          ),
          Expanded(
            child: FutureBuilder<MoodleResult<Map<String, dynamic>>>(
              future: _assignmentFuture,
              builder: (context, snapshot) {
                if (snapshot.connectionState != ConnectionState.done) {
                  return const Center(child: CircularProgressIndicator());
                }
                if (snapshot.hasError) {
                  dev.log(
                    'Error fetching assignment: ${snapshot.error}',
                    name: 'ActivityScreen',
                  );
                  return Center(child: Text('Error loading assignment'));
                }

                final assignment = snapshot.data!.data;
                if (assignment == null || assignment.isEmpty) {
                  return const Center(child: Text('Assignment not found.'));
                }
                return Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    _buildDetails(assignment),
                    const Divider(),
                    Expanded(
                      flex: 1,
                      child: _buildAttachments(
                        assignment['introattachments'] ??
                            assignment['activityattachments'],
                      ),
                    ),
                    const Divider(),
                    Padding(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 16.0,
                        vertical: 8.0,
                      ),
                      child: Row(
                        children: [
                          Icon(
                            Icons.group_work_rounded,
                            size: 20,
                            color: Theme.of(context).colorScheme.primary,
                          ),
                          const SizedBox(width: 8),
                          Text(
                            'Groups',
                            style: Theme.of(context).textTheme.titleMedium
                                ?.copyWith(
                                  fontWeight: FontWeight.bold,
                                  color: Theme.of(
                                    context,
                                  ).colorScheme.onSurface,
                                  letterSpacing: 0.5,
                                ),
                          ),
                          const Spacer(),
                        ],
                      ),
                    ),
                    Expanded(
                      flex: 2,
                      child:
                          FutureBuilder<
                            MoodleResult<List<Map<String, dynamic>>>
                          >(
                            future: _groupsFuture,
                            builder: (context, groupSnapshot) {
                              if (groupSnapshot.connectionState !=
                                  ConnectionState.done) {
                                return const Center(
                                  child: CircularProgressIndicator(),
                                );
                              }
                              if (snapshot.hasError) {
                                dev.log(
                                  'Error fetching groups: ${groupSnapshot.error}',
                                  name: 'GroupScreen',
                                );
                                return Center(
                                  child: Text('Error loading groups'),
                                );
                              }

                              final groups = groupSnapshot.data?.data ?? [];
                              if (groups.isEmpty) {
                                return const Center(
                                  child: Text('No group found'),
                                );
                              }
                              dev.log("$groups", name:"ActivityScreen:groups");

                              return Align(
                                alignment: Alignment.topCenter,
                                child: LayoutBuilder(
                                  builder: (context, contstraints) {
                                    return VerticalFadeListView(
                                      width: contstraints.maxWidth / 2,
                                      children: groups
                                          .map(
                                            (groupData) => GroupCardListItem(
                                              group: Group.fromMoodleJson(groupData),
                                            ),
                                          )
                                          .toList(),
                                    );
                                  },
                                ),
                              );
                            },
                          ),
                    ),
                  ],
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}

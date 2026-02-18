import 'dart:developer' as dev;
import 'package:dcu_groups/screens/dashboard/components/fade_list_view.dart';
import 'package:dcu_groups/services/auth/auth.dart';
import 'package:dcu_groups/services/moodle_integration/moodle_result.dart';
import 'package:flutter/material.dart';
import 'package:dcu_groups/services/moodle_integration/moodle_db.dart';
import 'package:dcu_groups/services/db/models/models.dart';
import 'package:dcu_groups/components/group_cards/group_card_list_item.dart';
import 'package:dcu_groups/components/teacher_action_buttons.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';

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
  late Future<MoodleResult<Map<String, dynamic>>> _groupingFuture;

  @override
  void initState() {
    super.initState();
    _fetchAssignment();
    _fetchGroups();
    _fetchGrouping();
    Auth.serverUserNotifier.addListener(_onUserChanged);
  }

  void _onUserChanged() {
    _fetchAssignment();
    _fetchGroups();
    _fetchGrouping();
  }

  void _fetchGrouping() {
    setState(() {
      _groupingFuture = MoodleDatabase.getGroupingByAssignment(
        assignmentId: widget.assignmentId,
        courseId: widget.courseId,
      );
    });
  }

  @override
  void dispose() {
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

  void _fetchGroups() {
    setState(() {
      _groupsFuture = MoodleDatabase.createOrFetchServerGroups(
        courseId: widget.courseId,
        assignmentId: widget.assignmentId,
      );
    });
  }

  Widget _buildHeader(MoodleResult<Map<String, dynamic>>? assignmentResult) {
    final colorScheme = Theme.of(context).colorScheme;
    final assignment = assignmentResult?.data;

    Widget content;

    if (assignmentResult == null) {
      content = const Expanded(
        child: Center(
          child: SizedBox(
            width: 80,
            height: 80,
            child: CircularProgressIndicator(strokeWidth: 2),
          ),
        ),
      );
    } else if (!assignmentResult.ok ||
        assignment == null ||
        assignment.isEmpty) {
      content = Expanded(
        child: Text(
          assignmentResult.error ?? 'Assignment not found',
          style: TextStyle(
            color: colorScheme.error,
            fontWeight: FontWeight.w500,
          ),
          overflow: TextOverflow.ellipsis,
        ),
      );
    } else {
      content = Expanded(
        child: Row(
          children: [
            ClipRRect(
              borderRadius: BorderRadius.circular(12),
              child: Image.network(
                assignment['courseimage'] ?? '',
                width: 80,
                height: 80,
                fit: BoxFit.cover,
                errorBuilder: (_, __, ___) => Container(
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
                assignment['name'] ?? 'Untitled Assignment',
                style: TextStyle(
                  fontSize: 20,
                  fontWeight: FontWeight.bold,
                  color: colorScheme.onSurface,
                ),
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
              ),
            ),
          ],
        ),
      );
    }

    return Hero(
      tag: "assignment-${widget.assignmentId}",
      child: Material(
        color: Colors.transparent,
        child: Container(
          width: double.infinity,
          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 16),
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
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 8),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.center,
                    children: [
                      IconButton(
                        icon: const Icon(Icons.arrow_back),
                        color: colorScheme.primary,
                        onPressed: () => Navigator.of(context).pop(),
                      ),
                      const SizedBox(width: 4),
                      content,
                    ],
                  ),
                  TeacherActionButtons(
                    courseId: widget.courseId,
                    assignmentId: widget.assignmentId,
                    groupingFuture: _groupingFuture,
                    onComplete: () {
                      _fetchGroups();
                    },
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  String _stripHtml(String html) {
    return html
        .replaceAll(RegExp(r'<[^>]*>'), '')
        .replaceAll('&amp;', '&')
        .replaceAll('&lt;', '<')
        .replaceAll('&gt;', '>')
        .replaceAll('&quot;', '"')
        .replaceAll('&#39;', "'")
        .replaceAll('&nbsp;', ' ')
        .trim();
  }

  Widget _buildDetails(Map<String, dynamic> assignment) {
    final colorScheme = Theme.of(context).colorScheme;
    final dueDate = DateTime.fromMillisecondsSinceEpoch(
      (assignment['duedate'] ?? 0) * 1000,
    );
    final formattedDate = DateFormat('MMM dd, yyyy - HH:mm').format(dueDate);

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
          Row(
            children: [
              Icon(
                Icons.calendar_today,
                size: 16,
                color: colorScheme.onSurface.withAlpha(204),
              ),
              const SizedBox(width: 6),
              Text(
                'Due: $formattedDate',
                style: TextStyle(
                  fontSize: 14,
                  color: colorScheme.onSurface.withAlpha(204),
                ),
              ),
            ],
          ),
          const SizedBox(height: 4),
          Row(
            children: [
              Icon(
                Icons.grade,
                size: 16,
                color: colorScheme.onSurface.withAlpha(204),
              ),
              const SizedBox(width: 6),
              Text(
                'Grade: ${assignment['grade'] ?? 'N/A'}',
                style: TextStyle(
                  fontSize: 14,
                  color: colorScheme.onSurface.withAlpha(204),
                ),
              ),
            ],
          ),
          if (assignment['intro'] != null && assignment['intro'].isNotEmpty)
            Padding(
              padding: const EdgeInsets.only(top: 8),
              child: Text(
                _stripHtml(assignment['intro']),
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

  Widget _buildYourGroup() {
    final colorScheme = Theme.of(context).colorScheme;
    return FutureBuilder<MoodleResult<List<Map<String, dynamic>>>>(
      future: _groupsFuture,
      builder: (context, snapshot) {
        if (snapshot.connectionState != ConnectionState.done) {
          return const Padding(
            padding: EdgeInsets.all(16),
            child: Center(
              child: SizedBox(
                width: 20,
                height: 20,
                child: CircularProgressIndicator(strokeWidth: 2),
              ),
            ),
          );
        }

        final groups = snapshot.data?.data ?? [];
        final currentUid = Auth.serverUser?.firebaseUid;

        Map<String, dynamic>? myGroup;
        if (currentUid != null) {
          for (final group in groups) {
            final members = group['members'] as List<dynamic>? ?? [];
            for (final m in members) {
              if (m['user_id']?.toString() == currentUid) {
                myGroup = group;
                break;
              }
            }
            if (myGroup != null) break;
          }
        }

        return Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Icon(
                    Icons.person,
                    size: 20,
                    color: colorScheme.primary,
                  ),
                  const SizedBox(width: 8),
                  Text(
                    'Your Group',
                    style: Theme.of(context).textTheme.titleMedium?.copyWith(
                          fontWeight: FontWeight.bold,
                          color: colorScheme.onSurface,
                          letterSpacing: 0.5,
                        ),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              if (myGroup != null)
                InkWell(
                  onTap: () {
                    GoRouter.of(context).push('/group/${myGroup!['id']}');
                  },
                  borderRadius: BorderRadius.circular(12),
                  child: Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: colorScheme.primaryContainer.withAlpha(77),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Row(
                      children: [
                        Icon(Icons.group, color: colorScheme.primary),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                myGroup['name'] ?? 'Unnamed Group',
                                style: TextStyle(
                                  fontWeight: FontWeight.w600,
                                  color: colorScheme.onSurface,
                                ),
                              ),
                              Text(
                                '${(myGroup['members'] as List<dynamic>? ?? []).length} members',
                                style: TextStyle(
                                  fontSize: 12,
                                  color: colorScheme.onSurface.withAlpha(179),
                                ),
                              ),
                            ],
                          ),
                        ),
                        Icon(
                          Icons.arrow_forward_ios,
                          size: 16,
                          color: colorScheme.onSurface.withAlpha(128),
                        ),
                      ],
                    ),
                  ),
                )
              else
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: colorScheme.surfaceContainerHighest.withAlpha(77),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Text(
                    'Not in a group yet',
                    style: TextStyle(
                      color: colorScheme.onSurface.withAlpha(179),
                    ),
                  ),
                ),
            ],
          ),
        );
      },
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
                    ConstrainedBox(
                      constraints: const BoxConstraints(maxHeight: 120),
                      child: _buildAttachments(
                        assignment['introattachments'] ??
                            assignment['activityattachments'],
                      ),
                    ),
                    const Divider(),
                    _buildYourGroup(),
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
                          Hero(
                            tag:
                                "/course/${widget.courseId}/assignment/${widget.assignmentId}/user-groups",
                            child: Material(
                              color: Colors.transparent,
                              child: InkWell(
                                onTap: () {
                                  GoRouter.of(context).push(
                                    "/course/${widget.courseId}/assignment/${widget.assignmentId}/user-groups",
                                  );
                                },
                                borderRadius: BorderRadius.circular(8),
                                child: Padding(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 12,
                                    vertical: 6,
                                  ),
                                  child: Row(
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      Text(
                                        'View All',
                                        style: TextStyle(
                                          color: Theme.of(
                                            context,
                                          ).colorScheme.primary,
                                          fontWeight: FontWeight.w600,
                                        ),
                                      ),
                                      const SizedBox(width: 4),
                                      Icon(
                                        Icons.arrow_forward,
                                        size: 18,
                                        color: Theme.of(
                                          context,
                                        ).colorScheme.primary,
                                      ),
                                    ],
                                  ),
                                ),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                    Expanded(
                      flex: 2,
                      child: FutureBuilder<MoodleResult<List<Map<String, dynamic>>>>(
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
                            return Center(child: Text('Error loading groups'));
                          }

                          final groups = groupSnapshot.data?.data ?? [];
                          if (groups.isEmpty) {
                            return const Center(child: Text('No group found'));
                          }
                          dev.log("$groups", name: "ActivityScreen:groups");

                          return Align(
                            alignment: Alignment.topCenter,
                            child: LayoutBuilder(
                              builder: (context, contstraints) {
                                return VerticalFadeListView(
                                  width: contstraints.maxWidth / 2,
                                  children: groups
                                      .map(
                                        (groupData) => Hero(
                                          tag:
                                              "/course/${widget.courseId}/assignment/${widget.assignmentId}/user-groups",
                                          child: GroupCardListItem(
                                            group: Group.fromJson(
                                              groupData,
                                            ),
                                            onTapOverride: (context, group) {
                                              GoRouter.of(context).push(
                                                "/group/${group.id}",
                                              );
                                            },
                                          ),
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

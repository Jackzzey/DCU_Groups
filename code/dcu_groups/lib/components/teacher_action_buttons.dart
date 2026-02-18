import 'dart:developer' as dev;
import 'package:flutter/material.dart';
import 'package:dcu_groups/services/moodle_integration/moodle_db.dart';
import 'package:dcu_groups/services/moodle_integration/moodle_result.dart';
import 'package:go_router/go_router.dart';

class TeacherActionButtons extends StatelessWidget {
  final int courseId;
  final int assignmentId;
  final Future<MoodleResult<Map<String, dynamic>>> groupingFuture;
  final VoidCallback? onComplete;

  const TeacherActionButtons({
    super.key,
    required this.courseId,
    required this.assignmentId,
    required this.groupingFuture,
    this.onComplete,
  });

  Future<void> _forceGroupEveryone(BuildContext context) async {
    try {
      final groupingResult = await groupingFuture;

      if (!groupingResult.ok || groupingResult.data == null) {
        if (context.mounted) {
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
        if (context.mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('Invalid grouping ID'),
              backgroundColor: Colors.red,
            ),
          );
        }
        return;
      }

      final confirm = await showDialog<bool>(
        context: context,
        builder: (context) => AlertDialog(
          title: const Text('Force Group Everyone'),
          content: const Text(
            'This will assign all ungrouped students to groups automatically. Continue?',
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(context).pop(false),
              child: const Text('Cancel'),
            ),
            TextButton(
              onPressed: () => Navigator.of(context).pop(true),
              child: const Text('Confirm'),
            ),
          ],
        ),
      );

      if (confirm != true || !context.mounted) return;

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
                  Text('Grouping all students...'),
                ],
              ),
            ),
          ),
        ),
      );

      final result = await MoodleDatabase.forceGroupAll(
        groupingId: groupingId,
        courseId: groupingResult.data!['course_id'],
      );

      if (context.mounted) {
        Navigator.of(context).pop();

        if (result.ok && result.data != null) {
          final assigned = result.data!['users_assigned'] ?? 0;
          final skipped = result.data!['users_skipped'] ?? 0;

          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text(
                'Done! $assigned students assigned, $skipped already grouped.',
              ),
              backgroundColor: Colors.green,
              duration: const Duration(seconds: 4),
            ),
          );

          onComplete?.call();
        } else {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text('Failed: ${result.error}'),
              backgroundColor: Colors.red,
            ),
          );
        }
      }
    } catch (e) {
      dev.log('Error in force group: $e', name: 'TeacherActionButtons');
      if (context.mounted) {
        Navigator.of(context).pop();
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Error: $e'), backgroundColor: Colors.red),
        );
      }
    }
  }

  Future<void> _pushToMoodle(BuildContext context) async {
    try {
      final groupingResult = await groupingFuture;

      if (!groupingResult.ok || groupingResult.data == null) {
        if (context.mounted) {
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
        if (context.mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('Invalid grouping ID'),
              backgroundColor: Colors.red,
            ),
          );
        }
        return;
      }

      if (context.mounted) {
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
        assignmentId: assignmentId,
        courseId: groupingResult.data!['course_id'] as int?,
      );

      if (context.mounted) {
        Navigator.of(context).pop();

        if (result.ok && result.data != null) {
          final groupsSynced = result.data!['groups_synced'] ?? 0;
          final membersSynced = result.data!['members_synced'] ?? 0;

          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text(
                'Pushed $groupsSynced groups with $membersSynced members to Moodle!',
              ),
              backgroundColor: Colors.green,
              duration: const Duration(seconds: 4),
            ),
          );

          onComplete?.call();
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
      dev.log('Error pushing to Moodle: $e', name: 'TeacherActionButtons');
      if (context.mounted) {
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

    return FutureBuilder<MoodleResult<Map<String, dynamic>>>(
      future: MoodleDatabase.isTeacherForCourse(courseId),
      builder: (context, snapshot) {
        final data = snapshot.data?.data;
        final isTeacher = data?['is_teacher'] == true;

        if (!isTeacher) return const SizedBox.shrink();

        return Padding(
          padding: const EdgeInsets.only(top: 12),
          child: Column(
            children: [
              Row(
                children: [
                  Expanded(
                    child: FilledButton.icon(
                      onPressed: () => _forceGroupEveryone(context),
                      icon: Icon(Icons.group_add, color: colorScheme.onPrimary),
                      label: Text(
                        'Force Group All',
                        style: TextStyle(color: colorScheme.onPrimary),
                      ),
                      style: FilledButton.styleFrom(
                        backgroundColor: colorScheme.primary,
                        padding: const EdgeInsets.symmetric(vertical: 10),
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: FilledButton.icon(
                      onPressed: () => _pushToMoodle(context),
                      icon: Icon(
                        Icons.cloud_upload,
                        color: colorScheme.onPrimary,
                      ),
                      label: Text(
                        'Push to Moodle',
                        style: TextStyle(color: colorScheme.onPrimary),
                      ),
                      style: FilledButton.styleFrom(
                        backgroundColor: colorScheme.primary,
                        padding: const EdgeInsets.symmetric(vertical: 10),
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              SizedBox(
                width: double.infinity,
                child: FilledButton.icon(
                  onPressed: () {
                    GoRouter.of(context).push(
                      '/academia/teacher-setup?courseId=$courseId&assignmentId=$assignmentId',
                    );
                  },
                  icon: Icon(Icons.settings, color: colorScheme.onPrimary),
                  label: Text(
                    'Setup Groups',
                    style: TextStyle(color: colorScheme.onPrimary),
                  ),
                  style: FilledButton.styleFrom(
                    backgroundColor: colorScheme.primary,
                    padding: const EdgeInsets.symmetric(vertical: 10),
                  ),
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}

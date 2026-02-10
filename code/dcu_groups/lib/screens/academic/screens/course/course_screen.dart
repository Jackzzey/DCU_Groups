import 'dart:developer' as dev;
import 'package:dcu_groups/screens/academic/components/activity_list_item.dart';
import 'package:dcu_groups/screens/dashboard/components/fade_list_view.dart';
import 'package:dcu_groups/services/auth/auth.dart';
import 'package:dcu_groups/services/moodle_integration/moodle_result.dart';
import 'package:flutter/material.dart';
import 'package:dcu_groups/services/moodle_integration/moodle_integration.dart';
import 'package:go_router/go_router.dart';

class CourseScreen extends StatefulWidget {
  final int courseId;
  final String? courseTitle;
  final String? courseImage;

  const CourseScreen({
    super.key,
    required this.courseId,
    this.courseTitle,
    this.courseImage,
  });

  @override
  State<CourseScreen> createState() => _CourseScreenState();
}

class _CourseScreenState extends State<CourseScreen> {
  late Future<MoodleResult<Map<String, dynamic>>> _courseFuture;

  @override
  void initState() {
    super.initState();
    _fetchCourseWithAssignments();
    Auth.serverUserNotifier.addListener(_onUserChanged);
  }

  @override
  void dispose() {
    Auth.serverUserNotifier.removeListener(_onUserChanged);
    super.dispose();
  }

  void _onUserChanged() {
    _fetchCourseWithAssignments();
  }

  void _fetchCourseWithAssignments() {
    _courseFuture = MoodleIntegration.getUserCourseWithAssignments(
      courseId: widget.courseId,
    );
  }

  Widget _buildHeader(MoodleResult<Map<String, dynamic>>? courseResult) {
    final colorScheme = Theme.of(context).colorScheme;
    final isLoading = courseResult == null;
    if (courseResult == null || !courseResult.ok) {
      dev.log(
        "Failed to load course: ${courseResult?.error}",
        name: "_buildHeader",
      );
      return Center(
        child: Text(
          'Failed to load course',
          textAlign: TextAlign.center,
          style: TextStyle(color: colorScheme.error),
        ),
      );
    }
    final course = courseResult.data;
    if (course == null) {
      return const Center(child: Text('Course not found.'));
    }
    return Hero(
      tag: "course-${widget.courseId}",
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
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 12),
                  child: IconButton(
                    icon: const Icon(Icons.arrow_back),
                    color: colorScheme.primary,
                    onPressed: () => Navigator.of(context).pop(),
                  ),
                ),
                const SizedBox(width: 8),
                ClipRRect(
                  borderRadius: BorderRadius.circular(12),
                  child: Image.network(
                    course['courseimage'] ?? widget.courseImage ?? '',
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
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        course['fullname'] ??
                            widget.courseTitle ??
                            'Loading...',
                        style: TextStyle(
                          fontSize: 20,
                          fontWeight: FontWeight.bold,
                          color: colorScheme.onSurface,
                        ),
                      ),
                      if (!isLoading) ...[
                        const SizedBox(height: 4),
                        Text(
                          'Shortname: ${course['shortname'] ?? ''}',
                          style: TextStyle(
                            fontSize: 14,
                            color: colorScheme.onSurface.withAlpha(179),
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          'Enrolled: ${course['enrolledusercount'] ?? 0} students',
                          style: TextStyle(
                            fontSize: 14,
                            color: colorScheme.onSurface.withAlpha(179),
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
                if (!isLoading)
                  Icon(
                    course['completed'] == true
                        ? Icons.check_circle
                        : Icons.circle_outlined,
                    color: course['completed'] == true
                        ? Colors.green
                        : Colors.grey,
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;

    return Scaffold(
      body: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          FutureBuilder<MoodleResult<Map<String, dynamic>>>(
            future: _courseFuture,
            builder: (context, snapshot) {
              return _buildHeader(snapshot.data);
            },
          ),

          Expanded(
            child: FutureBuilder<MoodleResult<Map<String, dynamic>>>(
              future: _courseFuture,
              builder: (context, snapshot) {
                if (snapshot.connectionState != ConnectionState.done) {
                  return const Center(child: CircularProgressIndicator());
                }
                if (snapshot.hasError) {
                  dev.log(
                    'Error fetching course: ${snapshot.error}',
                    name: 'CourseScreen',
                  );
                  return Center(child: Text('Error loading course'));
                }

                final course = snapshot.data!.data;
                if (course == null || course.isEmpty) {
                  return const Center(child: Text('Course not found.'));
                }
                return Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const SizedBox(height: 16),
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 16),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Course Details',
                            style: TextStyle(
                              fontSize: 18,
                              fontWeight: FontWeight.bold,
                              color: colorScheme.onSurface,
                            ),
                          ),
                          const SizedBox(height: 8),
                          Text(
                            'Format: ${course['format'] ?? ''}',
                            style: TextStyle(
                              fontSize: 14,
                              color: colorScheme.onSurface.withAlpha(204),
                            ),
                          ),
                          Text(
                            'Start Date: ${DateTime.fromMillisecondsSinceEpoch((course['startdate'] ?? 0) * 1000)}',
                            style: TextStyle(
                              fontSize: 14,
                              color: colorScheme.onSurface.withAlpha(204),
                            ),
                          ),
                          Text(
                            'End Date: ${DateTime.fromMillisecondsSinceEpoch((course['enddate'] ?? 0) * 1000)}',
                            style: TextStyle(
                              fontSize: 14,
                              color: colorScheme.onSurface.withAlpha(204),
                            ),
                          ),
                          const SizedBox(height: 16),
                        ],
                      ),
                    ),

                    Expanded(
                      child: Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 16),
                        child: Container(
                          decoration: BoxDecoration(
                            color: colorScheme.surfaceContainerHighest
                                .withAlpha(26),
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              const Padding(
                                padding: EdgeInsets.all(12.0),
                                child: Text(
                                  'Assignments',
                                  style: TextStyle(
                                    fontWeight: FontWeight.bold,
                                    fontSize: 16,
                                  ),
                                ),
                              ),
                              const Divider(height: 1),
                              Expanded(
                                child: Align(
                                  alignment: Alignment.topCenter,
                                  child: LayoutBuilder(
                                    builder: (context, constraints) {
                                      return VerticalFadeListView(
                                        width: constraints.maxWidth / 2,
                                        height: constraints.maxHeight,
                                        padding: const EdgeInsets.symmetric(
                                          horizontal: 4,
                                          vertical: 4,
                                        ),
                                        children:
                                            (course['assignments'] as List<dynamic>?)?.map((
                                              assignment,
                                            ) {
                                              return ActivityListItem(
                                                name:
                                                    assignment['name'] ??
                                                    'Unnamed Assignment',
                                                course:
                                                    course['fullname'] ?? '',
                                                dueDate:
                                                    assignment['duedate'] !=
                                                        null
                                                    ? DateTime.fromMillisecondsSinceEpoch(
                                                        assignment['duedate'] *
                                                            1000,
                                                      )
                                                    : DateTime.now(),
                                                isGroup:
                                                    assignment['teamsubmission'] ==
                                                    true,
                                                onTap: () {
                                                  GoRouter.of(context).push(
                                                    "/course/${course['id']}/assignment/${assignment['id']}",
                                                  );
                                                },
                                              );
                                            }).toList() ??
                                            [
                                              SizedBox(
                                                width: double.infinity,
                                                child: Padding(
                                                  padding: const EdgeInsets.all(
                                                    16,
                                                  ),
                                                  child: Text(
                                                    'No assignments yet.',
                                                  ),
                                                ),
                                              ),
                                            ],
                                      );
                                    },
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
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

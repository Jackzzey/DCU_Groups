import 'package:dcu_groups/screens/academic/components/activity_list_item.dart';
import 'package:dcu_groups/screens/academic/components/course_list_item.dart';
import 'package:dcu_groups/screens/academic/components/teacher_button.dart';
import 'package:dcu_groups/screens/dashboard/components/fade_list_view.dart';
import 'package:dcu_groups/screens/academic/components/moodle_sync_card.dart';
import 'package:dcu_groups/components/responsive_scaffold.dart';
import 'package:dcu_groups/screens/interfaces/nav_screen.dart';
import 'package:dcu_groups/screens/types/screen_info.dart';
<<<<<<< HEAD
=======
import 'package:dcu_groups/services/auth/auth.dart';
>>>>>>> e32441277066619e15fd160499c3c8f389b56f3e
import 'package:dcu_groups/services/moodle_integration/moodle_db.dart';
import 'package:dcu_groups/services/moodle_integration/moodle_result.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:material_symbols_icons/symbols.dart';
import 'dart:developer' as dev;

class AcademicScreen extends StatefulWidget implements NavScreen {
  const AcademicScreen({super.key});

  @override
  final String title = "Academia";

  static ScreenInfo get info => const ScreenInfo(
        routeName: '/academia',
        navLabel: 'Academia',
        navIcon: Icons.school,
      );

  @override
  State<AcademicScreen> createState() => _AcademicScreenState();
}

class _AcademicScreenState extends State<AcademicScreen> {
  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    return ResponsiveScaffold(
      title: widget.title,
      body: Column(
        children: [
          LayoutBuilder(
            builder: (context, constraints) {
              final headerHeight = MediaQuery.of(context).padding.top + 125;
              return SizedBox(
                height: headerHeight,
                child: Container(
                  decoration: BoxDecoration(
                    color: colorScheme.secondaryContainer,
                  ),
                  child: Padding(
                    padding: EdgeInsets.all(headerHeight / 10),
                    child: HeaderSection(),
                  ),
                ),
              );
            },
          ),
          Expanded(child: ActivityExplorer()),
        ],
      ),
      showFab: false,
    );
  }
}

class HeaderSection extends StatelessWidget {
  const HeaderSection({super.key});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    return Row(
      children: [
        AspectRatio(
          aspectRatio: 1,
          child: LayoutBuilder(
            builder: (context, constraints) {
              return Container(
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.all(
                    Radius.circular(constraints.maxHeight / 20),
                  ),
                  color: colorScheme.inversePrimary,
                ),
                child: Padding(
                  padding: EdgeInsets.all(constraints.maxHeight / 10),
                  child: Icon(Symbols.browse),
                ),
              );
            },
          ),
        ),
        Expanded(
          child: LayoutBuilder(
            builder: (context, constraints) {
              return Padding(
                padding: EdgeInsets.all(constraints.maxHeight / 5),
                child: FittedBox(
                  fit: BoxFit.scaleDown,
                  alignment: Alignment.centerLeft,
                  child: Text(
                    "Moodle",
                    style: TextStyle(
                      color: colorScheme.onSecondaryContainer,
                      fontSize: 32,
                    ),
                  ),
                ),
              );
            },
          ),
        ),
        Expanded(
          child: Container(
            alignment: Alignment.centerRight,
            child: Row(
              mainAxisAlignment: MainAxisAlignment.end,
              children: [
                Flexible(
                  child: AspectRatio(aspectRatio: 1, child: TeacherButton()),
                ),
                const SizedBox(width: 12),
                Flexible(
                  child: AspectRatio(
                    aspectRatio: 1,
                    child: MoodleSyncCard(
                      onSyncComplete: () {
                        final activityExplorerState = context
                            .findAncestorStateOfType<_ActivityExplorerState>();
                        activityExplorerState?._refetchData();
                      },
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }
}

class ActivityExplorer extends StatefulWidget {
  const ActivityExplorer({super.key});

  @override
  State<ActivityExplorer> createState() => _ActivityExplorerState();
}

class _ActivityExplorerState extends State<ActivityExplorer> {
<<<<<<< HEAD
  late Future<MoodleResult<List<Map<String, dynamic>>>> _coursesFuture;
  late Future<MoodleResult<List<dynamic>>> _activitiesFuture;
=======
  Future<MoodleResult<List<Map<String, dynamic>>>>? _coursesFuture;
  Future<MoodleResult<List<dynamic>>>? _activitiesFuture;
  int? _previousMoodleId;
>>>>>>> e32441277066619e15fd160499c3c8f389b56f3e

  @override
  void initState() {
    super.initState();
<<<<<<< HEAD
    _coursesFuture = MoodleDatabase.getUserCourses();
    _activitiesFuture = MoodleDatabase.getUserActivities();
=======
    _previousMoodleId = Auth.serverUserNotifier.user?.moodleId;
    Auth.serverUserNotifier.addListener(_onServerUserChanged);
    if (_previousMoodleId != null) {
      _coursesFuture = MoodleDatabase.getUserCourses();
      _activitiesFuture = MoodleDatabase.getUserActivities();
    }
  }

  @override
  void dispose() {
    Auth.serverUserNotifier.removeListener(_onServerUserChanged);
    super.dispose();
  }

  void _onServerUserChanged() {
    final currentMoodleId = Auth.serverUserNotifier.user?.moodleId;
    if (currentMoodleId != null && _previousMoodleId == null) {
      _refetchData();
    }
    _previousMoodleId = currentMoodleId;
>>>>>>> e32441277066619e15fd160499c3c8f389b56f3e
  }

  void _refetchData() {
    setState(() {
      _coursesFuture = MoodleDatabase.getUserCourses();
      _activitiesFuture = MoodleDatabase.getUserActivities();
    });
  }

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;

    return DefaultTabController(
      length: 2,
      child: Column(
        children: [
          Material(
            color: colorScheme.surfaceContainerHigh,
            child: TabBar(
              labelColor: colorScheme.onSurface,
              unselectedLabelColor: colorScheme.onSurface.withAlpha(175),
              indicatorColor: colorScheme.primary,
              indicatorSize: TabBarIndicatorSize.tab,
              tabs: const [
                Tab(text: 'Courses'),
                Tab(text: 'Activities'),
              ],
            ),
          ),
          Expanded(
            child: TabBarView(
              children: [
<<<<<<< HEAD
                FutureBuilder<MoodleResult<List<Map<String, dynamic>>>>(
                  future: _coursesFuture,
                  builder: (context, snapshot) {
                    if (!snapshot.hasData) {
                      return const Center(child: CircularProgressIndicator());
                    }
                    final courses = snapshot.data!;
                    return _buildCoursesList(courses, context, colorScheme);
                  },
                ),
                FutureBuilder<MoodleResult<List<dynamic>>>(
                  future: _activitiesFuture,
                  builder: (context, snapshot) {
                    if (!snapshot.hasData) {
                      return const Center(child: CircularProgressIndicator());
                    }
                    final activities = snapshot.data!;
                    return _buildActivitiesList(
                      activities,
                      context,
                      colorScheme,
                    );
                  },
                ),
=======
                _coursesFuture == null
                    ? _buildSyncPending(colorScheme)
                    : FutureBuilder<MoodleResult<List<Map<String, dynamic>>>>(
                        future: _coursesFuture,
                        builder: (context, snapshot) {
                          if (!snapshot.hasData) {
                            return const Center(child: CircularProgressIndicator());
                          }
                          return _buildCoursesList(snapshot.data!, context, colorScheme);
                        },
                      ),
                _activitiesFuture == null
                    ? _buildSyncPending(colorScheme)
                    : FutureBuilder<MoodleResult<List<dynamic>>>(
                        future: _activitiesFuture,
                        builder: (context, snapshot) {
                          if (!snapshot.hasData) {
                            return const Center(child: CircularProgressIndicator());
                          }
                          return _buildActivitiesList(snapshot.data!, context, colorScheme);
                        },
                      ),
>>>>>>> e32441277066619e15fd160499c3c8f389b56f3e
              ],
            ),
          ),
        ],
      ),
    );
  }

<<<<<<< HEAD
=======
  Widget _buildSyncPending(ColorScheme colorScheme) {
    return Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          SizedBox(
            width: 24,
            height: 24,
            child: CircularProgressIndicator(strokeWidth: 2, color: colorScheme.primary),
          ),
          const SizedBox(height: 16),
          Text(
            'Syncing with Moodle...',
            style: TextStyle(color: colorScheme.onSurfaceVariant),
          ),
        ],
      ),
    );
  }

>>>>>>> e32441277066619e15fd160499c3c8f389b56f3e
  Widget _buildCoursesList(
    MoodleResult<List<Map<String, dynamic>>> coursesResult,
    BuildContext context,
    ColorScheme colorScheme,
  ) {
    if (!coursesResult.ok) {
      dev.log(
        "Failed to load courses: ${coursesResult.error}",
        name: "_buildCoursesList",
      );
      return Center(
        child: Text(
          'Failed to load courses',
          textAlign: TextAlign.center,
          style: TextStyle(color: colorScheme.error),
        ),
      );
    }
    final courses = coursesResult.data;
    if (courses == null || courses.isEmpty) {
      return const Center(child: Text('No courses found.'));
    }
    return Align(
      alignment: Alignment.topCenter,
      child: LayoutBuilder(
        builder: (context, constraints) {
          return VerticalFadeListView(
            width: constraints.maxWidth / 2,
            height: constraints.maxHeight,
            padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 4),
            children: courses.map((course) {
              return Hero(
                tag: "course-${course['id']}",
                child: CourseListItem(
                  title: course['fullname'] ?? 'Unnamed Course',
                  subtitle: course['summary'] ?? '',
                  imageUrl: course['courseimage'],
                  onTap: () {
                    GoRouter.of(context).push("/course/${course['id']}");
                  },
                ),
              );
            }).toList(),
          );
        },
      ),
    );
  }

  Widget _buildActivitiesList(
    MoodleResult<List<dynamic>> activitiesResult,
    BuildContext context,
    ColorScheme colorScheme,
  ) {
    if (!activitiesResult.ok) {
      dev.log(
        "Failed to load activities: ${activitiesResult.error}",
        name: "_buildActivitiesList",
      );
      return Center(
        child: Text(
          'Failed to load activities',
          textAlign: TextAlign.center,
          style: TextStyle(color: colorScheme.error),
        ),
      );
    }
    final activities = activitiesResult.data;
    if (activities == null || activities.isEmpty) {
      return const Center(child: Text('No activities found.'));
    }
    return Align(
      alignment: Alignment.topCenter,
      child: LayoutBuilder(
        builder: (context, constraints) {
          return VerticalFadeListView(
            width: constraints.maxWidth / 2,
            height: constraints.maxHeight,
            padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 4),
            children: activities.map((activity) {
              debugPrint(activity.toString());
              return ActivityListItem(
                name: activity['name'] ?? 'Unnamed Activity',
                course: activity['courseName'] ?? '',
                dueDate: activity['duedate'] != null
                    ? DateTime.fromMillisecondsSinceEpoch(
                        (activity['duedate'] as int) * 1000,
                      )
                    : DateTime.now(),
                isGroup: (activity['teamsubmission'] as int?) == 1,
                onTap: () {
                  GoRouter.of(context).push(
                    "/course/${activity['course']}/assignment/${activity["id"]}",
                  );
                },
              );
            }).toList(),
          );
        },
      ),
    );
  }
}
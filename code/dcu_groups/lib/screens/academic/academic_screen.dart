import 'package:dcu_groups/screens/dashboard/components/fade_list_view.dart';
import 'package:dcu_groups/components/moodle_sync_card.dart';
import 'package:dcu_groups/components/responsive_scaffold.dart';
import 'package:dcu_groups/screens/interfaces/nav_screen.dart';
import 'package:dcu_groups/screens/types/screen_info.dart';
import 'package:dcu_groups/services/moodle_integration.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:material_symbols_icons/symbols.dart';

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
                    "Activites",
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
            child: AspectRatio(aspectRatio: 1, child: MoodleSyncCard()),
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
  late Future<List<dynamic>> _coursesFuture;
  late Future<List<dynamic>> _activitiesFuture;

  @override
  void initState() {
    super.initState();
    _coursesFuture = MoodleIntegration.getUserCourses();
    _activitiesFuture = MoodleIntegration.getUserActivities();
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
                // Courses Tab
                FutureBuilder<List<dynamic>>(
                  future: _coursesFuture,
                  builder: (context, snapshot) {
                    if (!snapshot.hasData) {
                      return const Center(child: CircularProgressIndicator());
                    }
                    final courses = snapshot.data!;
                    return _buildCoursesList(courses, context);
                  },
                ),
                FutureBuilder<List<dynamic>>(
                  future: _activitiesFuture,
                  builder: (context, snapshot) {
                    if (!snapshot.hasData) {
                      return const Center(child: CircularProgressIndicator());
                    }
                    final activities = snapshot.data!;
                    return _buildActivitiesList(activities, context);
                  },
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildCoursesList(List<dynamic> courses, BuildContext context) {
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
                child: Course(
                  title: course['fullname'] ?? 'Unnamed Course',
                  subtitle: course['summary'] ?? '',
                  imageUrl: course?["courseimage"],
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

  Widget _buildActivitiesList(List<dynamic> activities, BuildContext context) {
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
              return Activity(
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

class Course extends StatefulWidget {
  final String title;
  final String subtitle;
  final String? imageUrl;
  final VoidCallback? onTap;

  const Course({
    super.key,
    required this.title,
    required this.subtitle,
    this.imageUrl,
    this.onTap,
  });

  @override
  State<Course> createState() => _CourseState();
}

class _CourseState extends State<Course> {
  bool _hovering = false;

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      child: AspectRatio(
        aspectRatio: 5 / 1,
        child: Material(
          color: Colors.transparent,
          child: InkWell(
            borderRadius: BorderRadius.circular(12),
            onTap: widget.onTap,
            onHover: (h) => setState(() => _hovering = h),
            hoverColor: Colors.transparent,
            child: AnimatedScale(
              scale: _hovering ? 1.01 : 1.0,
              duration: const Duration(milliseconds: 200),
              curve: Curves.easeInOut,
              child: Container(
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(
                    color: colorScheme.outlineVariant,
                    width: 1,
                  ),
                ),
                child: Card(
                  elevation: _hovering ? 8 : 4,
                  margin: EdgeInsets.zero,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                  clipBehavior: Clip.antiAlias,
                  child: Container(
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
                    child: Row(
                      children: [
                        AspectRatio(
                          aspectRatio: 1,
                          child: Padding(
                            padding: const EdgeInsets.all(8),
                            child: ClipRRect(
                              borderRadius: BorderRadius.circular(8),
                              child: widget.imageUrl != null
                                  ? Image.network(
                                      widget.imageUrl!,
                                      fit: BoxFit.cover,
                                      errorBuilder:
                                          (context, error, stackTrace) {
                                            return Container(
                                              color: colorScheme.primary
                                                  .withAlpha(38),
                                              child: Icon(
                                                Icons.school,
                                                color: colorScheme.primary,
                                                size: 32,
                                              ),
                                            );
                                          },
                                    )
                                  : Container(
                                      color: colorScheme.primary.withAlpha(38),
                                      child: Icon(
                                        Icons.school,
                                        color: colorScheme.primary,
                                        size: 32,
                                      ),
                                    ),
                            ),
                          ),
                        ),

                        Expanded(
                          child: Padding(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 16,
                              vertical: 12,
                            ),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                Flexible(
                                  child: FittedBox(
                                    fit: BoxFit.scaleDown,
                                    alignment: Alignment.centerLeft,
                                    child: Text(
                                      widget.title,
                                      style: const TextStyle(
                                        fontSize: 16,
                                        fontWeight: FontWeight.bold,
                                      ),
                                    ),
                                  ),
                                ),
                                const SizedBox(height: 4),
                                Flexible(
                                  child: FittedBox(
                                    fit: BoxFit.scaleDown,
                                    alignment: Alignment.centerLeft,
                                    child: Text(
                                      widget.subtitle,
                                      style: TextStyle(
                                        fontSize: 14,
                                        color: colorScheme.onSurface.withAlpha(
                                          179,
                                        ),
                                      ),
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),

                        Padding(
                          padding: const EdgeInsets.all(12),
                          child: Container(
                            width: 36,
                            height: 36,
                            decoration: BoxDecoration(
                              shape: BoxShape.circle,
                              gradient: LinearGradient(
                                begin: Alignment.topLeft,
                                end: Alignment.bottomRight,
                                colors: [
                                  Colors.white.withAlpha(40),
                                  Colors.white.withAlpha(10),
                                ],
                              ),
                              border: Border.all(
                                color: Colors.white.withAlpha(80),
                              ),
                              boxShadow: [
                                BoxShadow(
                                  color: Colors.black.withAlpha(20),
                                  blurRadius: 4,
                                  offset: const Offset(0, 2),
                                ),
                              ],
                            ),
                            child: Icon(
                              Icons.arrow_forward_ios_rounded,
                              size: 14,
                              color: colorScheme.onSurface.withAlpha(220),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class Activity extends StatefulWidget {
  final String name;
  final String course;
  final DateTime dueDate;
  final bool isGroup;
  final VoidCallback? onTap;

  const Activity({
    super.key,
    required this.name,
    required this.course,
    required this.dueDate,
    required this.isGroup,
    this.onTap,
  });

  @override
  State<Activity> createState() => _ActivityState();
}

class _ActivityState extends State<Activity> {
  bool _hovering = false;

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      child: AspectRatio(
        aspectRatio: 5 / 1,
        child: Material(
          color: Colors.transparent,
          child: InkWell(
            borderRadius: BorderRadius.circular(12),
            onTap: widget.onTap,
            onHover: (h) => setState(() => _hovering = h),
            hoverColor: Colors.transparent,
            child: AnimatedScale(
              scale: _hovering ? 1.01 : 1.0,
              duration: const Duration(milliseconds: 200),
              curve: Curves.easeInOut,
              child: Container(
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(
                    color: colorScheme.outlineVariant,
                    width: 1,
                  ),
                ),
                child: Card(
                  elevation: _hovering ? 8 : 4,
                  margin: EdgeInsets.zero,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                  clipBehavior: Clip.antiAlias,
                  child: Container(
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
                    child: Row(
                      children: [
                        AspectRatio(
                          aspectRatio: 1,
                          child: Padding(
                            padding: const EdgeInsets.all(8),
                            child: Container(
                              decoration: BoxDecoration(
                                borderRadius: BorderRadius.circular(8),
                                color: colorScheme.primary.withAlpha(38),
                              ),
                              child: Icon(
                                widget.isGroup ? Icons.group : Icons.person,
                                color: colorScheme.primary,
                                size: 32,
                              ),
                            ),
                          ),
                        ),
                        Expanded(
                          child: Padding(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 16,
                              vertical: 12,
                            ),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                Flexible(
                                  child: FittedBox(
                                    fit: BoxFit.scaleDown,
                                    alignment: Alignment.centerLeft,
                                    child: Text(
                                      widget.name,
                                      style: const TextStyle(
                                        fontSize: 16,
                                        fontWeight: FontWeight.bold,
                                      ),
                                    ),
                                  ),
                                ),
                                const SizedBox(height: 4),
                                Flexible(
                                  child: FittedBox(
                                    fit: BoxFit.scaleDown,
                                    alignment: Alignment.centerLeft,
                                    child: Text(
                                      widget.course,
                                      style: TextStyle(
                                        fontSize: 14,
                                        color: colorScheme.onSurface.withAlpha(
                                          179,
                                        ),
                                      ),
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                        Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 12),
                          child: FittedBox(
                            fit: BoxFit.scaleDown,
                            child: Text(
                              "Due ${widget.dueDate.day}/${widget.dueDate.month}/${widget.dueDate.year}",
                              style: TextStyle(
                                fontSize: 14,
                                color: colorScheme.onSurface.withAlpha(179),
                              ),
                            ),
                          ),
                        ),
                        Padding(
                          padding: const EdgeInsets.all(12),
                          child: Container(
                            width: 36,
                            height: 36,
                            decoration: BoxDecoration(
                              shape: BoxShape.circle,
                              gradient: LinearGradient(
                                begin: Alignment.topLeft,
                                end: Alignment.bottomRight,
                                colors: [
                                  Colors.white.withAlpha(40),
                                  Colors.white.withAlpha(10),
                                ],
                              ),
                              border: Border.all(
                                color: Colors.white.withAlpha(80),
                              ),
                              boxShadow: [
                                BoxShadow(
                                  color: Colors.black.withAlpha(20),
                                  blurRadius: 4,
                                  offset: const Offset(0, 2),
                                ),
                              ],
                            ),
                            child: Icon(
                              Icons.arrow_forward_ios_rounded,
                              size: 14,
                              color: colorScheme.onSurface.withAlpha(220),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

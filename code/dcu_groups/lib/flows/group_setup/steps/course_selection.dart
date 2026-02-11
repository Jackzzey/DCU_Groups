import 'package:dcu_groups/services/db/course_database_service.dart';
import 'package:dcu_groups/flows/group_setup/group_notifier.dart';
import 'package:dcu_groups/services/db/models/user.dart';
import 'package:flutter/material.dart';

enum GroupAction { join, create }

class SelectCourseAssignmentPage extends StatefulWidget {
  final GroupNotifier notifier;

  const SelectCourseAssignmentPage({super.key, required this.notifier});

  @override
  State<SelectCourseAssignmentPage> createState() =>
      _SelectCourseAssignmentPageState();
}

class _SelectCourseAssignmentPageState
    extends State<SelectCourseAssignmentPage> {
  Course? selectedCourse;
  Assignment? selectedAssignment;

  bool outsideCourse = false;
  bool outsideAssignment = false;

  GroupAction? groupAction;

  late Future<List<Course>> _coursesFuture;
  late Future<List<Assignment>> _assignmentsFuture;

  @override
  void initState() {
    super.initState();
    _coursesFuture = CourseDatabase.instance.getCoursesWithMoodleSync();
    _assignmentsFuture = Future.value([]);
  }

  void _onCourseSelected(Course? course) {
    setState(() {
      selectedCourse = course;
      selectedAssignment = null;
      _assignmentsFuture = course != null
          ? CourseDatabase.instance.getAssignmentsForCourse(course.code)
          : Future.value([]);
    });
  }

  void _onAssignmentSelected(Assignment? assignment) {
    setState(() {
      selectedAssignment = assignment;
    });
  }

  void _handleContinue() {
    widget.notifier.update(
      course: outsideCourse ? null : selectedCourse,
      assignment: outsideAssignment ? null : selectedAssignment,
    );

    if (groupAction == GroupAction.join) {
      Navigator.pushNamed(context, '/groups/join');
    } else {
      Navigator.pushNamed(context, '/groups/create');
    }
  }

  @override
  Widget build(BuildContext context) {
    final canContinue =
        outsideCourse ||
        outsideAssignment ||
        (selectedAssignment != null && groupAction != null);

    return Scaffold(
      appBar: AppBar(title: const Text('Create Academic Group')),
      body: Padding(
        padding: const EdgeInsets.all(16),
        child: ListView(
          children: [
            _buildCourseSection(),
            if (!outsideCourse) _buildAssignmentSection(),
            if (!outsideCourse &&
                !outsideAssignment &&
                selectedAssignment != null)
              _buildGroupActionSection(),
            const SizedBox(height: 24),
            ElevatedButton(
              onPressed: canContinue ? _handleContinue : null,
              child: const Text('Continue'),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildCourseSection() {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text('Select Module', style: TextStyle(fontSize: 18)),
            const SizedBox(height: 8),
            FutureBuilder<List<Course>>(
              future: _coursesFuture,
              builder: (context, snapshot) {
                if (snapshot.connectionState != ConnectionState.done) {
                  return const CircularProgressIndicator();
                }
                if (snapshot.hasError) {
                  return const Text('Error loading courses');
                }
                final courses = snapshot.data ?? [];
                if (courses.isEmpty) return const Text('No courses available');

                return DropdownButtonFormField<Course>(
                  value: selectedCourse,
                  items: courses.map((course) {
                    return DropdownMenuItem<Course>(
                      value: course,
                      child: Text('${course.code} - ${course.name}'),
                    );
                  }).toList(),
                  onChanged: (value) => _onCourseSelected(value),
                  decoration: InputDecoration(
                    labelText: 'Select a Course',
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(8),
                    ),
                  ),
                );
              },
            ),
            const SizedBox(height: 8),
            CheckboxListTile(
              value: outsideCourse,
              title: const Text('Create group outside a Module'),
              onChanged: (value) {
                setState(() {
                  outsideCourse = value ?? false;
                  selectedCourse = null;
                  selectedAssignment = null;
                  _assignmentsFuture = Future.value([]);
                });
              },
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildAssignmentSection() {
    return Card(
      margin: const EdgeInsets.only(top: 16),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text('Select Assignment', style: TextStyle(fontSize: 18)),
            const SizedBox(height: 8),
            FutureBuilder<List<Assignment>>(
              future: _assignmentsFuture,
              builder: (context, snapshot) {
                if (snapshot.connectionState != ConnectionState.done) {
                  return const CircularProgressIndicator();
                }
                if (snapshot.hasError) {
                  return const Text('Error loading assignments');
                }
                final assignments = snapshot.data ?? [];
                if (assignments.isEmpty) {
                  return const Text('No assignments available');
                }

                return DropdownButtonFormField<Assignment>(
                  value: selectedAssignment,
                  items: assignments.map((assignment) {
                    return DropdownMenuItem<Assignment>(
                      value: assignment,
                      child: Text(assignment.name),
                    );
                  }).toList(),
                  onChanged: outsideAssignment ? null : _onAssignmentSelected,
                  decoration: const InputDecoration(
                    labelText: 'Assignment',
                    border: OutlineInputBorder(),
                  ),
                );
              },
            ),
            const SizedBox(height: 8),
            CheckboxListTile(
              value: outsideAssignment,
              title: const Text('Create group outside an assignment'),
              onChanged: (value) {
                setState(() {
                  outsideAssignment = value ?? false;
                  selectedAssignment = null;
                });
              },
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildGroupActionSection() {
    return Card(
      margin: const EdgeInsets.only(top: 16),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'What would you like to do?',
              style: TextStyle(fontSize: 18),
            ),
            const SizedBox(height: 8),
            RadioListTile<GroupAction>(
              value: GroupAction.join,
              groupValue: groupAction,
              title: const Text('Join an existing group'),
              onChanged: (value) => setState(() => groupAction = value),
            ),
            RadioListTile<GroupAction>(
              value: GroupAction.create,
              groupValue: groupAction,
              title: const Text('Create your own group'),
              onChanged: (value) => setState(() => groupAction = value),
            ),
          ],
        ),
      ),
    );
  }
}

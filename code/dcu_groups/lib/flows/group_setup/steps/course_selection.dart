import 'dart:developer' as dev;
import 'package:dcu_groups/flows/group_setup/group_notifier.dart';
import 'package:dcu_groups/services/moodle_integration/moodle_integration.dart';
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
  int? selectedCourseId;
  int? selectedAssignmentId;

  bool outsideCourse = false;
  bool outsideAssignment = false;

  GroupAction? groupAction;

  List<Map<String, dynamic>> courses = [];
  List<Map<String, dynamic>> assignments = [];

  bool loadingCourses = false;
  bool loadingAssignments = false;

  @override
  void initState() {
    super.initState();
    _loadCourses();
  }

  Future<void> _loadCourses() async {
    setState(() => loadingCourses = true);

    final result = await MoodleIntegration.getUserCourses();
    if (result.ok && result.data != null) {
      setState(() {
        courses = result.data!;
      });
    } else {
      dev.log('Failed to load courses', name: 'SelectCourseAssignmentPage');
    }

    setState(() => loadingCourses = false);
  }

  Future<void> _loadAssignments(int courseId) async {
    setState(() {
      loadingAssignments = true;
      assignments = [];
      selectedAssignmentId = null;
    });

    final result = await MoodleIntegration.getUserCourseWithAssignments(
      courseId: courseId,
    );

    if (result.ok && result.data?['assignments'] != null) {
      setState(() {
        assignments = List<Map<String, dynamic>>.from(
          result.data!['assignments'],
        );
      });
    } else {
      dev.log('Failed to load assignments', name: 'SelectCourseAssignmentPage');
    }

    setState(() => loadingAssignments = false);
  }

  void _continue() {
    widget.notifier.update(
      moodleCourseId: outsideCourse ? null : selectedCourseId,
      moodleAssignmentId: outsideAssignment ? null : selectedAssignmentId,
    );

    Navigator.pushNamed(
      context,
      groupAction == GroupAction.join ? '/groups/join' : '/groups/create',
    );
  }

  @override
  Widget build(BuildContext context) {
    final canContinue =
        outsideCourse ||
        outsideAssignment ||
        (selectedAssignmentId != null && groupAction != null);

    return Scaffold(
      appBar: AppBar(title: const Text('Academic Group Setup')),
      body: Padding(
        padding: const EdgeInsets.all(16),
        child: ListView(
          children: [
            /// COURSE
            Card(
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text('Select Course', style: TextStyle(fontSize: 18)),
                    const SizedBox(height: 8),

                    loadingCourses
                        ? const CircularProgressIndicator()
                        : DropdownButtonFormField<int>(
                            value: selectedCourseId,
                            items: courses.map((c) {
                              return DropdownMenuItem<int>(
                                value: c['id'],
                                child: Text(
                                  c['fullname'] ?? c['shortname'] ?? 'Unknown',
                                ),
                              );
                            }).toList(),
                            onChanged: outsideCourse
                                ? null
                                : (value) {
                                    setState(() {
                                      selectedCourseId = value;
                                    });
                                    if (value != null) {
                                      _loadAssignments(value);
                                    }
                                  },
                            decoration: const InputDecoration(
                              border: OutlineInputBorder(),
                              labelText: 'Course',
                            ),
                          ),

                    CheckboxListTile(
                      value: outsideCourse,
                      title: const Text('Create group outside a course'),
                      onChanged: (v) {
                        setState(() {
                          outsideCourse = v ?? false;
                          selectedCourseId = null;
                          selectedAssignmentId = null;
                        });
                      },
                    ),
                  ],
                ),
              ),
            ),

            /// ASSIGNMENT
            if (!outsideCourse)
              Card(
                margin: const EdgeInsets.only(top: 16),
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        'Select Assignment',
                        style: TextStyle(fontSize: 18),
                      ),
                      const SizedBox(height: 8),

                      loadingAssignments
                          ? const CircularProgressIndicator()
                          : DropdownButtonFormField<int>(
                              value: selectedAssignmentId,
                              items: assignments.map((a) {
                                return DropdownMenuItem<int>(
                                  value: a['id'],
                                  child: Text(a['name'] ?? 'Unnamed'),
                                );
                              }).toList(),
                              onChanged: outsideAssignment
                                  ? null
                                  : (value) => setState(
                                      () => selectedAssignmentId = value,
                                    ),
                              decoration: const InputDecoration(
                                border: OutlineInputBorder(),
                                labelText: 'Assignment',
                              ),
                            ),

                      CheckboxListTile(
                        value: outsideAssignment,
                        title: const Text('Create group outside assignment'),
                        onChanged: (v) {
                          setState(() {
                            outsideAssignment = v ?? false;
                            selectedAssignmentId = null;
                          });
                        },
                      ),
                    ],
                  ),
                ),
              ),

            /// ACTION
            if (!outsideCourse &&
                !outsideAssignment &&
                selectedAssignmentId != null)
              Card(
                margin: const EdgeInsets.only(top: 16),
                child: Column(
                  children: [
                    RadioListTile<GroupAction>(
                      value: GroupAction.join,
                      groupValue: groupAction,
                      title: const Text('Join group'),
                      onChanged: (v) => setState(() => groupAction = v),
                    ),
                    RadioListTile<GroupAction>(
                      value: GroupAction.create,
                      groupValue: groupAction,
                      title: const Text('Create group'),
                      onChanged: (v) => setState(() => groupAction = v),
                    ),
                  ],
                ),
              ),

            const SizedBox(height: 24),

            ElevatedButton(
              onPressed: canContinue ? _continue : null,
              child: const Text('Continue'),
            ),
          ],
        ),
      ),
    );
  }
}

import 'dart:developer' as dev;
import 'package:dcu_groups/components/responsive_scaffold.dart';
import 'package:dcu_groups/services/moodle_integration/moodle_integration.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

// may need additional features

class TeacherGroupSetupPage extends StatefulWidget {
  final int? courseId;
  final int? assignmentId;

  const TeacherGroupSetupPage({super.key, this.courseId, this.assignmentId});

  @override
  State<TeacherGroupSetupPage> createState() => _TeacherGroupSetupPageState();
}

class _TeacherGroupSetupPageState extends State<TeacherGroupSetupPage> {
  final _formKey = GlobalKey<FormState>();

  int _maxGroupSize = 5;
  int _minGroupSize = 2;
  int _maxGroups = 10;
  bool _allowSelfEnrollment = true;
  bool _requireApproval = false;
  bool _enableSmartAssign = true;
  bool _enableRandomAssign = true;
  DateTime? _enrollmentDeadline;

  int? _selectedCourseId;
  int? _selectedAssignmentId;
  List<Map<String, dynamic>> _courses = [];
  List<Map<String, dynamic>> _assignments = [];
  bool _isLoadingCourses = false;
  bool _isLoadingAssignments = false;
  bool _showSelectionForm = false;

  @override
  void initState() {
    super.initState();
    _showSelectionForm = widget.courseId == null || widget.assignmentId == null;

    if (_showSelectionForm) {
      _fetchCourses();
    } else {
      _selectedCourseId = widget.courseId;
      _selectedAssignmentId = widget.assignmentId;
    }
  }

  Future<void> _fetchCourses() async {
    setState(() {
      _isLoadingCourses = true;
    });

    try {
      final result = await MoodleIntegration.getUserCourses();
      if (result.ok && result.data != null) {
        setState(() {
          _courses = result.data!;
          _isLoadingCourses = false;
        });
      } else {
        setState(() {
          _isLoadingCourses = false;
        });
        dev.log(
          'Failed to load courses: ${result.error}',
          name: 'TeacherGroupSetupPage',
        );
      }
    } catch (e) {
      setState(() {
        _isLoadingCourses = false;
      });
      dev.log('Error loading courses: $e', name: 'TeacherGroupSetupPage');
    }
  }

  Future<void> _fetchAssignments(int courseId) async {
    setState(() {
      _isLoadingAssignments = true;
      _assignments = [];
      _selectedAssignmentId = null;
    });

    try {
      final result = await MoodleIntegration.getUserCourseWithAssignments(
        courseId: courseId,
      );
      if (result.ok && result.data?["assignments"] != null) {
        setState(() {
          _assignments = result.data?["assignments"]!;
          _isLoadingAssignments = false;
        });
      } else {
        setState(() {
          _isLoadingAssignments = false;
        });
        dev.log(
          'Failed to load assignments: ${result.error}',
          name: 'TeacherGroupSetupPage',
        );
      }
    } catch (e) {
      setState(() {
        _isLoadingAssignments = false;
      });
      dev.log('Error loading assignments: $e', name: 'TeacherGroupSetupPage');
    }
  }

  void _proceedToSettings() {
    if (_selectedCourseId != null && _selectedAssignmentId != null) {
      setState(() {
        _showSelectionForm = false;
      });
    } else {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Please select both a course and an assignment'),
          backgroundColor: Colors.orange,
        ),
      );
    }
  }

  void _saveSettings() {
    if (_formKey.currentState!.validate()) {
      _formKey.currentState!.save();

      dev.log(
        'Saving group settings: max=$_maxGroupSize, min=$_minGroupSize, maxGroups=$_maxGroups',
        name: 'TeacherGroupSetupPage',
      );

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Group settings saved successfully'),
          backgroundColor: Colors.green,
        ),
      );
    }
  }

  Future<void> _selectDeadline() async {
    final DateTime? picked = await showDatePicker(
      context: context,
      initialDate:
          _enrollmentDeadline ?? DateTime.now().add(const Duration(days: 7)),
      firstDate: DateTime.now(),
      lastDate: DateTime.now().add(const Duration(days: 365)),
    );

    if (picked != null) {
      setState(() {
        _enrollmentDeadline = picked;
      });
    }
  }

  Widget _buildNumberField({
    required String label,
    required int initialValue,
    required Function(int) onChanged,
    int? min,
    int? max,
  }) {
    return TextFormField(
      initialValue: initialValue.toString(),
      decoration: InputDecoration(
        labelText: label,
        border: const OutlineInputBorder(),
      ),
      keyboardType: TextInputType.number,
      inputFormatters: [FilteringTextInputFormatter.digitsOnly],
      validator: (value) {
        if (value == null || value.isEmpty) {
          return 'Please enter a value';
        }
        final number = int.tryParse(value);
        if (number == null) {
          return 'Please enter a valid number';
        }
        if (min != null && number < min) {
          return 'Value must be at least $min';
        }
        if (max != null && number > max) {
          return 'Value must be at most $max';
        }
        return null;
      },
      onSaved: (value) {
        onChanged(int.parse(value!));
      },
    );
  }

  Widget _buildSwitchTile({
    required String title,
    String? subtitle,
    required bool value,
    required Function(bool) onChanged,
  }) {
    return SwitchListTile(
      title: Text(title),
      subtitle: subtitle != null ? Text(subtitle) : null,
      value: value,
      onChanged: onChanged,
    );
  }

  Widget _buildSelectionForm() {
    final colorScheme = Theme.of(context).colorScheme;

    return Padding(
      padding: const EdgeInsets.all(16.0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Select Course and Assignment',
            style: Theme.of(
              context,
            ).textTheme.titleLarge?.copyWith(fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 24),
          _isLoadingCourses
              ? const Center(child: CircularProgressIndicator())
              : DropdownButtonFormField<int>(
                  decoration: const InputDecoration(
                    labelText: 'Course',
                    border: OutlineInputBorder(),
                    prefixIcon: Icon(Icons.school),
                  ),
                  initialValue: _selectedCourseId,
                  items: _courses.map((course) {
                    return DropdownMenuItem<int>(
                      value: course['id'] as int,
                      child: Text(
                        course['fullname'] ??
                            course['shortname'] ??
                            'Unknown Course',
                      ),
                    );
                  }).toList(),
                  onChanged: (value) {
                    if (value != null) {
                      setState(() {
                        _selectedCourseId = value;
                      });
                      _fetchAssignments(value);
                    }
                  },
                ),
          const SizedBox(height: 16),
          _isLoadingAssignments
              ? const Center(child: CircularProgressIndicator())
              : DropdownButtonFormField<int>(
                  decoration: const InputDecoration(
                    labelText: 'Assignment',
                    border: OutlineInputBorder(),
                    prefixIcon: Icon(Icons.assignment),
                  ),
                  initialValue: _selectedAssignmentId,
                  items: _assignments.map((assignment) {
                    return DropdownMenuItem<int>(
                      value: assignment['id'] as int,
                      child: Text(assignment['name'] ?? 'Unknown Assignment'),
                    );
                  }).toList(),
                  onChanged: _selectedCourseId == null
                      ? null
                      : (value) {
                          setState(() {
                            _selectedAssignmentId = value;
                          });
                        },
                ),
          const SizedBox(height: 24),
          SizedBox(
            width: double.infinity,
            height: 48,
            child: ElevatedButton(
              onPressed:
                  _selectedCourseId != null && _selectedAssignmentId != null
                  ? _proceedToSettings
                  : null,
              style: ElevatedButton.styleFrom(
                backgroundColor: colorScheme.primary,
                foregroundColor: colorScheme.onPrimary,
              ),
              child: const Text('Continue to Settings'),
            ),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;

    return ResponsiveScaffold(
      title: " Group Settings",
      body: Hero(
        tag: "/academia/teacher-setup",
        child: Material(
          child: _showSelectionForm
              ? _buildSelectionForm()
              : Form(
                  key: _formKey,
                  child: ListView(
                    padding: const EdgeInsets.all(16.0),
                    children: [
                      Text(
                        'Group Size Limits',
                        style: Theme.of(context).textTheme.titleLarge?.copyWith(
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      const SizedBox(height: 16),
                      _buildNumberField(
                        label: 'Maximum Group Size',
                        initialValue: _maxGroupSize,
                        onChanged: (value) => _maxGroupSize = value,
                        min: 2,
                        max: 20,
                      ),
                      const SizedBox(height: 16),
                      _buildNumberField(
                        label: 'Minimum Group Size',
                        initialValue: _minGroupSize,
                        onChanged: (value) => _minGroupSize = value,
                        min: 1,
                        max: 10,
                      ),
                      const SizedBox(height: 16),
                      _buildNumberField(
                        label: 'Maximum Number of Groups',
                        initialValue: _maxGroups,
                        onChanged: (value) => _maxGroups = value,
                        min: 1,
                        max: 100,
                      ),
                      const SizedBox(height: 24),
                      const Divider(),
                      const SizedBox(height: 16),
                      Text(
                        'Enrollment Settings',
                        style: Theme.of(context).textTheme.titleLarge?.copyWith(
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      const SizedBox(height: 8),
                      _buildSwitchTile(
                        title: 'Allow Self-Enrollment',
                        subtitle: 'Students can join groups on their own',
                        value: _allowSelfEnrollment,
                        onChanged: (value) {
                          setState(() {
                            _allowSelfEnrollment = value;
                          });
                        },
                      ),
                      _buildSwitchTile(
                        title: 'Require Approval',
                        subtitle: 'Teacher must approve group memberships',
                        value: _requireApproval,
                        onChanged: (value) {
                          setState(() {
                            _requireApproval = value;
                          });
                        },
                      ),
                      const SizedBox(height: 16),
                      ListTile(
                        title: const Text('Enrollment Deadline'),
                        subtitle: Text(
                          _enrollmentDeadline != null
                              ? 'Due: ${_enrollmentDeadline!.toString().split(' ')[0]}'
                              : 'No deadline set',
                        ),
                        trailing: const Icon(Icons.calendar_today),
                        onTap: _selectDeadline,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(8),
                          side: BorderSide(color: colorScheme.outline),
                        ),
                      ),
                      const SizedBox(height: 24),
                      const Divider(),
                      const SizedBox(height: 16),
                      Text(
                        'Assignment Features',
                        style: Theme.of(context).textTheme.titleLarge?.copyWith(
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      const SizedBox(height: 8),
                      _buildSwitchTile(
                        title: 'Enable Smart Assign',
                        subtitle:
                            'Allow algorithmic group assignment based on preferences',
                        value: _enableSmartAssign,
                        onChanged: (value) {
                          setState(() {
                            _enableSmartAssign = value;
                          });
                        },
                      ),
                      _buildSwitchTile(
                        title: 'Enable Random Assign',
                        subtitle: 'Allow random group assignment',
                        value: _enableRandomAssign,
                        onChanged: (value) {
                          setState(() {
                            _enableRandomAssign = value;
                          });
                        },
                      ),
                      const SizedBox(height: 32),
                      SizedBox(
                        height: 48,
                        child: ElevatedButton(
                          onPressed: _saveSettings,
                          style: ElevatedButton.styleFrom(
                            backgroundColor: colorScheme.primary,
                            foregroundColor: colorScheme.onPrimary,
                          ),
                          child: const Text('Save Settings'),
                        ),
                      ),
                    ],
                  ),
                ),
        ),
      ),
    );
  }
}

import 'dart:developer' as dev;
import 'package:dcu_groups/components/responsive_scaffold.dart';
import 'package:dcu_groups/services/moodle_integration/moodle_db.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

class TeacherGroupSetupPage extends StatefulWidget {
  final int? courseId;
  final int? assignmentId;
  final int? groupingId;

  const TeacherGroupSetupPage({
    super.key,
    this.courseId,
    this.assignmentId,
    this.groupingId,
  });

  @override
  State<TeacherGroupSetupPage> createState() => _TeacherGroupSetupPageState();
}

class _TeacherGroupSetupPageState extends State<TeacherGroupSetupPage> {
  final _formKey = GlobalKey<FormState>();

  int _maxGroupSize = 5;
  int _minGroupSize = 2;
  DateTime? _enrollmentDeadline;
  bool _autoGroupAfterEnrollment = true;
  String _lateJoinerPolicy = 'fill_gaps';
  bool _professionalNetworking = false;
  bool _heterogeneousGrouping = false;
  bool _allowRecollaboration = true;

  int? _selectedCourseId;
  int? _selectedAssignmentId;
  int? _groupingId;
  List<Map<String, dynamic>> _courses = [];
  List<Map<String, dynamic>> _assignments = [];
  bool _isLoadingCourses = false;
  bool _isLoadingAssignments = false;
  bool _isLoadingSettings = false;
  bool _isSaving = false;
  bool _showSelectionForm = false;
  bool _isTeacher = false;
  bool _checkingTeacher = false;

  @override
  void initState() {
    super.initState();
    _showSelectionForm = widget.courseId == null || widget.assignmentId == null;
    _groupingId = widget.groupingId;

    if (_showSelectionForm) {
      _fetchCourses();
    } else {
      _selectedCourseId = widget.courseId;
      _selectedAssignmentId = widget.assignmentId;
      if (_selectedAssignmentId != null) {
        _fetchGroupingSettings(_selectedAssignmentId!);
      }
    }
  }

  Future<void> _checkTeacher(int courseId) async {
    setState(() => _checkingTeacher = true);

    bool isTeacher = false;

    try {
      final result = await MoodleDatabase.isTeacherForCourse(courseId);

      if (result.ok && result.data != null) {
        isTeacher = result.data!['is_teacher'] == true;
      }
    } catch (_) {}

    if (!mounted) return;

    setState(() {
      _isTeacher = isTeacher;
      _checkingTeacher = false;
    });
  }

  Future<void> _fetchCourses() async {
    setState(() {
      _isLoadingCourses = true;
    });

    try {
      final result = await MoodleDatabase.getUserCourses();
      if (result.ok && result.data != null) {
        setState(() {
          _courses = result.data!;
          _isLoadingCourses = false;
        });
      } else {
        setState(() {
          _isLoadingCourses = false;
        });
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text('Failed to load courses: ${result.error}'),
              backgroundColor: Colors.red,
            ),
          );
        }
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
      final result = await MoodleDatabase.getUserCourseWithAssignments(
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
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text('Failed to load assignments: ${result.error}'),
              backgroundColor: Colors.red,
            ),
          );
        }
      }
    } catch (e) {
      setState(() {
        _isLoadingAssignments = false;
      });
      dev.log('Error loading assignments: $e', name: 'TeacherGroupSetupPage');
    }
  }

  Future<void> _fetchGroupingSettings(int assignmentId) async {
    setState(() {
      _isLoadingSettings = true;
    });

    try {
      final result = await MoodleDatabase.getGroupingSettings(
        assignmentId: assignmentId,
      );

      if (result.ok && result.data != null) {
        final data = result.data!;
        setState(() {
          _groupingId = data['grouping_id'] as int?;

          if (data['settings'] != null) {
            final settings = data['settings'] as Map<String, dynamic>;
            _maxGroupSize = settings['max_group_size'] ?? 5;
            _minGroupSize = settings['min_group_size'] ?? 2;

            if (settings['enrollment_deadline'] != null) {
              _enrollmentDeadline = DateTime.tryParse(
                settings['enrollment_deadline'] as String,
              );
            }

            _autoGroupAfterEnrollment =
                settings['auto_group_after_enrollment'] ?? true;
            final rawPolicy = settings['late_joiner_policy'];

            if (rawPolicy == 'fillgaps') {
              _lateJoinerPolicy = 'fill_gaps';
            } else if (rawPolicy == 'overflow') {
              _lateJoinerPolicy = 'overflow';
            } else {
              _lateJoinerPolicy = 'fill_gaps';
            }

            _professionalNetworking =
                settings['professional_networking'] ?? false;
            _heterogeneousGrouping =
                settings['heterogeneous_grouping'] ?? false;
            _allowRecollaboration = settings['allow_recollaboration'] ?? true;
          }

          _isLoadingSettings = false;
        });
      } else {
        setState(() {
          _isLoadingSettings = false;
        });
      }
    } catch (e) {
      setState(() {
        _isLoadingSettings = false;
      });
      dev.log('Error loading settings: $e', name: 'TeacherGroupSetupPage');
    }
  }

  void _proceedToSettings() {
    if (!_isTeacher) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Only teachers can access group settings'),
          backgroundColor: Colors.red,
        ),
      );
      return;
    }

    if (_selectedCourseId != null && _selectedAssignmentId != null) {
      _fetchGroupingSettings(_selectedAssignmentId!);
      setState(() {
        _showSelectionForm = false;
      });
    }
  }

  Future<void> _saveSettings() async {
    if (!_formKey.currentState!.validate()) {
      return;
    }

    if (_minGroupSize > _maxGroupSize) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Minimum group size cannot exceed maximum group size'),
          backgroundColor: Colors.red,
        ),
      );
      return;
    }

    _formKey.currentState!.save();

    setState(() {
      _isSaving = true;
    });

    try {
      final result = await MoodleDatabase.saveGroupingSettings(
        assignmentId: _selectedAssignmentId!,
        groupingId: _groupingId,
        courseId: _selectedCourseId,
        settings: {
          'max_group_size': _maxGroupSize,
          'min_group_size': _minGroupSize,
          'enrollment_deadline': _enrollmentDeadline?.toIso8601String(),
          'auto_group_after_enrollment': _autoGroupAfterEnrollment,
          'late_joiner_policy': _lateJoinerPolicy,
          'professional_networking': _professionalNetworking,
          'heterogeneous_grouping': _heterogeneousGrouping,
          'allow_recollaboration': _allowRecollaboration,
        },
      );

      setState(() {
        _isSaving = false;
      });

      if (result.ok) {
        if (result.data?['grouping_id'] != null) {
          setState(() {
            _groupingId = result.data!['grouping_id'] as int;
          });
        }

        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('Group settings saved successfully'),
              backgroundColor: Colors.green,
            ),
          );
        }
      } else {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text('Failed to save settings: ${result.error}'),
              backgroundColor: Colors.red,
            ),
          );
        }
      }
    } catch (e) {
      setState(() {
        _isSaving = false;
      });
      dev.log('Error saving settings: $e', name: 'TeacherGroupSetupPage');
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Error: $e'), backgroundColor: Colors.red),
        );
      }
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
      final TimeOfDay? pickedTime = await showTimePicker(
        context: context,
        initialTime: TimeOfDay.fromDateTime(
          _enrollmentDeadline ?? DateTime.now(),
        ),
      );

      if (pickedTime != null) {
        setState(() {
          _enrollmentDeadline = DateTime(
            picked.year,
            picked.month,
            picked.day,
            pickedTime.hour,
            pickedTime.minute,
          );
        });
      }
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
                  initialValue:
                      _courses.any((c) => c['id'] == _selectedCourseId)
                      ? _selectedCourseId
                      : null,
                  items: _courses.map((course) {
                    return DropdownMenuItem<int>(
                      value: course['id'] as int,
                      child: Text(course['fullname'] ?? 'Unknown Course'),
                    );
                  }).toList(),
                  onChanged: (value) {
                    if (value != null) {
                      setState(() {
                        _selectedCourseId = value;
                        _isTeacher = false;
                      });
                      _checkTeacher(value);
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
                  initialValue:
                      _assignments.any((a) => a['id'] == _selectedAssignmentId)
                      ? _selectedAssignmentId
                      : null,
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
                  (_selectedCourseId != null &&
                      _selectedAssignmentId != null &&
                      _isTeacher &&
                      !_checkingTeacher)
                  ? _proceedToSettings
                  : null,
              child: _checkingTeacher
                  ? const CircularProgressIndicator()
                  : const Text('Continue to Settings'),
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
      title: "Group Settings",
      body: Hero(
        tag: "/academia/teacher-setup",
        child: Material(
          child: _showSelectionForm
              ? _buildSelectionForm()
              : _isLoadingSettings
              ? const Center(child: CircularProgressIndicator())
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
                      const SizedBox(height: 24),
                      const Divider(),
                      const SizedBox(height: 16),
                      Text(
                        'Enrollment Settings',
                        style: Theme.of(context).textTheme.titleLarge?.copyWith(
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      const SizedBox(height: 16),
                      ListTile(
                        title: const Text('Enrollment Deadline'),
                        subtitle: Text(
                          _enrollmentDeadline != null
                              ? 'Due: ${_enrollmentDeadline!.toString().substring(0, 16)}'
                              : 'No deadline set',
                        ),
                        trailing: const Icon(Icons.calendar_today),
                        onTap: _selectDeadline,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(8),
                          side: BorderSide(color: colorScheme.outline),
                        ),
                      ),
                      const SizedBox(height: 16),
                      _buildSwitchTile(
                        title: 'Auto-Group After Deadline',
                        subtitle:
                            'Automatically assign remaining students when deadline passes',
                        value: _autoGroupAfterEnrollment,
                        onChanged: (value) {
                          setState(() {
                            _autoGroupAfterEnrollment = value;
                          });
                        },
                      ),
                      const SizedBox(height: 16),
                      DropdownButtonFormField<String>(
                        decoration: const InputDecoration(
                          labelText: 'Late Joiner Policy',
                          border: OutlineInputBorder(),
                        ),
                        initialValue:
                            (_lateJoinerPolicy == 'fill_gaps' ||
                                _lateJoinerPolicy == 'overflow')
                            ? _lateJoinerPolicy
                            : null,
                        items: const [
                          DropdownMenuItem(
                            value: 'fill_gaps',
                            child: Text('Fill Gaps'),
                          ),
                          DropdownMenuItem(
                            value: 'overflow',
                            child: Text('Overflow'),
                          ),
                        ],
                        onChanged: (value) {
                          if (value != null) {
                            setState(() {
                              _lateJoinerPolicy = value;
                            });
                          }
                        },
                      ),
                      const SizedBox(height: 24),
                      const Divider(),
                      const SizedBox(height: 16),
                      Text(
                        'Algorithm Features',
                        style: Theme.of(context).textTheme.titleLarge?.copyWith(
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      const SizedBox(height: 8),
                      _buildSwitchTile(
                        title: 'Social Mixing',
                        subtitle:
                            'Encourage professional networking by mixing students',
                        value: _professionalNetworking,
                        onChanged: (value) {
                          setState(() {
                            _professionalNetworking = value;
                          });
                        },
                      ),
                      _buildSwitchTile(
                        title: 'Diversify Groups',
                        subtitle:
                            'Create heterogeneous groups based on student attributes',
                        value: _heterogeneousGrouping,
                        onChanged: (value) {
                          setState(() {
                            _heterogeneousGrouping = value;
                          });
                        },
                      ),
                      _buildSwitchTile(
                        title: 'Allow Re-collaboration',
                        subtitle:
                            'Students can work together in multiple assignments',
                        value: _allowRecollaboration,
                        onChanged: (value) {
                          setState(() {
                            _allowRecollaboration = value;
                          });
                        },
                      ),
                      const SizedBox(height: 32),
                      SizedBox(
                        height: 48,
                        child: ElevatedButton(
                          onPressed: _isSaving ? null : _saveSettings,
                          style: ElevatedButton.styleFrom(
                            backgroundColor: colorScheme.primary,
                            foregroundColor: colorScheme.onPrimary,
                          ),
                          child: _isSaving
                              ? const SizedBox(
                                  height: 24,
                                  width: 24,
                                  child: CircularProgressIndicator(
                                    strokeWidth: 2,
                                    color: Colors.white,
                                  ),
                                )
                              : const Text('Save Settings'),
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

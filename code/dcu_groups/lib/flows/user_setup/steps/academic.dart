import 'package:dcu_groups/components/moodle_sync_card.dart';
import 'package:flutter/material.dart';
import 'package:dcu_groups/models/user.dart';
import 'package:dcu_groups/flows/user_setup/user_notifier.dart';

const List<String> dummyDegrees = [
  'Computer Science',
  'Business',
  'Engineering',
];

const Map<String, List<String>> dummyCourses = {
  'Computer Science_1': ['Intro to CS', 'Math 101', 'Programming Basics'],
  'Computer Science_2': ['Data Structures', 'Algorithms', 'Discrete Math'],
  'Business_1': ['Intro to Business', 'Economics 101', 'Accounting Basics'],
  'Business_2': ['Marketing 101', 'Finance 101', 'Business Law'],
  'Engineering_1': ['Physics 101', 'Calculus 101', 'Mechanics Basics'],
  'Engineering_2': ['Thermodynamics', 'Electronics 101', 'Materials Science'],
};

class AcademicStep extends StatefulWidget {
  final UserNotifier userNotifier;
  final VoidCallback onNext;

  const AcademicStep({
    super.key,
    required this.userNotifier,
    required this.onNext,
  });

  @override
  State<AcademicStep> createState() => _AcademicStepState();
}

class _AcademicStepState extends State<AcademicStep> {
  String? _selectedDegree;
  int? _selectedYear;
  List<Course> _courses = [];

  final _degreeItems = dummyDegrees
      .map((d) => DropdownMenuItem(value: d, child: Text(d)))
      .toList();

  final _yearItems = List.generate(
    4,
    (i) => i + 1,
  ).map((y) => DropdownMenuItem(value: y, child: Text('Year $y'))).toList();

  @override
  void initState() {
    super.initState();

    final user = widget.userNotifier.user;
    if (user != null) {
      _syncFromUser(user);
    }

    widget.userNotifier.addListener(_onUserChanged);
  }

  @override
  void dispose() {
    widget.userNotifier.removeListener(_onUserChanged);
    super.dispose();
  }

  void _onUserChanged() {
    final user = widget.userNotifier.user;
    if (!mounted || user == null) return;

    _syncFromUser(user);
  }

  void _syncFromUser(User user) {
    setState(() {
      _selectedDegree = user.academic.degree.isNotEmpty
          ? user.academic.degree
          : null;
      _selectedYear = user.academic.year != 0 ? user.academic.year : null;
      _courses = List.from(user.academic.courses);
    });
  }

  void _updateCourses() {
    if (_selectedDegree != null && _selectedYear != null) {
      final key = '${_selectedDegree!}_${_selectedYear!}';
      final courseNames = dummyCourses[key] ?? [];
      _courses = courseNames
          .map(
            (name) => Course(
              code: name.substring(0, 3).toUpperCase(),
              name: name,
              semester: 'Fall 2026',
            ),
          )
          .toList();
    } else {
      _courses = [];
    }
  }

  void _commitUser() {
    if (widget.userNotifier.user == null) return;
    if (_selectedDegree == null || _selectedYear == null) return;

    widget.userNotifier.update(
      academic: AcademicProfile(
        degree: _selectedDegree!,
        year: _selectedYear!,
        courses: _courses,
      ),
    );
  }

  bool get _isFormValid => _selectedDegree != null && _selectedYear != null;

  @override
  Widget build(BuildContext context) {
    if (widget.userNotifier.user == null) {
      return const Center(child: CircularProgressIndicator());
    }
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final isWide = MediaQuery.of(context).size.width > 600;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Academic Details',
          style: theme.textTheme.headlineSmall?.copyWith(
            fontWeight: FontWeight.bold,
            color: colors.onSurface,
          ),
        ),
        const SizedBox(height: 8),
        Text(
          'Fill in your academic information or sync from Moodle',
          style: theme.textTheme.bodyMedium?.copyWith(
            color: colors.onSurface.withAlpha(150),
          ),
        ),
        const SizedBox(height: 32),
        Expanded(
          child: SingleChildScrollView(
            child: isWide
                ? _buildWideLayout(colors)
                : _buildNarrowLayout(colors),
          ),
        ),
      ],
    );
  }

  Widget _buildWideLayout(ColorScheme colors) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Expanded(child: _buildManualForm(colors)),
        const SizedBox(width: 48),
        Container(width: 1, height: 400, color: colors.onSurface.withAlpha(30)),
        const SizedBox(width: 48),
        Expanded(child: MoodleSyncCard()),
      ],
    );
  }

  Widget _buildNarrowLayout(ColorScheme colors) {
    return Column(
      children: [
        _buildManualForm(colors),
        const SizedBox(height: 32),
        Row(
          children: [
            Expanded(child: Divider(color: colors.onSurface.withAlpha(30))),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: Text(
                'OR',
                style: TextStyle(
                  fontWeight: FontWeight.bold,
                  color: colors.onSurface.withAlpha(180),
                ),
              ),
            ),
            Expanded(child: Divider(color: colors.onSurface.withAlpha(30))),
          ],
        ),
        const SizedBox(height: 32),
        MoodleSyncCard(),
        const SizedBox(height: 24),
      ],
    );
  }

  Widget _buildManualForm(ColorScheme colors) {
    final theme = Theme.of(context);

    return Card(
      color: colors.surface,
      elevation: 0,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12),
        side: BorderSide(color: colors.onSurface.withAlpha(30)),
      ),
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(Icons.edit_outlined, color: colors.primary),
                const SizedBox(width: 8),
                Text(
                  'Manual Entry',
                  style: theme.textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.bold,
                    color: colors.onSurface,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 24),
            DropdownButtonFormField<String>(
              value: _selectedDegree,
              decoration: InputDecoration(
                labelText: 'Degree Program',
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(8),
                ),
                prefixIcon: Icon(Icons.school_outlined, color: colors.primary),
              ),
              items: _degreeItems,
              onChanged: (v) {
                setState(() {
                  _selectedDegree = v;
                  _updateCourses();
                  _commitUser();
                });
              },
            ),
            const SizedBox(height: 20),
            DropdownButtonFormField<int>(
              value: _selectedYear,
              decoration: InputDecoration(
                labelText: 'Year of Study',
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(8),
                ),
                prefixIcon: Icon(
                  Icons.calendar_today_outlined,
                  color: colors.primary,
                ),
              ),
              items: _yearItems,
              onChanged: (v) {
                setState(() {
                  _selectedYear = v;
                  _updateCourses();
                  _commitUser();
                });
              },
            ),
            if (_courses.isNotEmpty) ...[
              const SizedBox(height: 24),
              Text(
                'Your Courses',
                style: theme.textTheme.titleMedium?.copyWith(
                  fontWeight: FontWeight.bold,
                  color: colors.onSurface,
                ),
              ),
              const SizedBox(height: 12),
              ..._courses.map(
                (c) => Padding(
                  padding: const EdgeInsets.only(bottom: 8),
                  child: Container(
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: colors.primary.withAlpha(20),
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Row(
                      children: [
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 8,
                            vertical: 4,
                          ),
                          decoration: BoxDecoration(
                            color: colors.primary.withAlpha(50),
                            borderRadius: BorderRadius.circular(4),
                          ),
                          child: Text(
                            c.code,
                            style: TextStyle(
                              fontWeight: FontWeight.bold,
                              fontSize: 12,
                              color: colors.primary,
                            ),
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Text(
                            c.name,
                            style: TextStyle(
                              fontSize: 14,
                              color: colors.onSurface,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ],
            const SizedBox(height: 24),
            SizedBox(
              width: double.infinity,
              child: ElevatedButton(
                onPressed: _isFormValid
                    ? () {
                        _commitUser();
                        widget.onNext();
                      }
                    : null,
                child: const Text('Continue'),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

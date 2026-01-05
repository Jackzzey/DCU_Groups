import 'package:flutter/material.dart';
import 'package:dcu_groups/models/user.dart';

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
  final User user;
  final VoidCallback onNext;

  const AcademicStep({super.key, required this.user, required this.onNext});

  @override
  State<AcademicStep> createState() => _AcademicStepState();
}

class _AcademicStepState extends State<AcademicStep> {
  String? _selectedDegree;
  int? _selectedYear;
  List<Course> _courses = [];
  bool _isLoading = false;

  final List<DropdownMenuItem<String>> _degreeItems = dummyDegrees
      .map((d) => DropdownMenuItem(value: d, child: Text(d)))
      .toList();

  final List<DropdownMenuItem<int>> _yearItems = List.generate(
    4,
    (i) => i + 1,
  ).map((y) => DropdownMenuItem(value: y, child: Text('Year $y'))).toList();

  @override
  void initState() {
    super.initState();
    _selectedDegree = widget.user.academic.degree.isNotEmpty
        ? widget.user.academic.degree
        : null;
    _selectedYear = widget.user.academic.year != 0
        ? widget.user.academic.year
        : null;
    _courses = widget.user.academic.courses;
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
    setState(() {});
  }

  void _updateUser() {
    widget.user.academic = AcademicProfile(
      degree: _selectedDegree!,
      year: _selectedYear!,
      courses: _courses,
    );
  }

  Future<void> _syncWithMoodle() async {
    setState(() => _isLoading = true);
    await Future.delayed(const Duration(seconds: 2));
    _selectedDegree = 'Computer Science';
    _selectedYear = 2;
    _updateCourses();
    _updateUser();
    setState(() => _isLoading = false);

    if (mounted) {
      final theme = Theme.of(context);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Successfully synced with Moodle!'),
          backgroundColor: theme.colorScheme.secondary,
        ),
      );
    }
  }

  bool get _isFormValid => _selectedDegree != null && _selectedYear != null;

  @override
  Widget build(BuildContext context) {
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
            color: colors.onBackground,
          ),
        ),
        const SizedBox(height: 8),
        Text(
          'Fill in your academic information or sync from Moodle',
          style: theme.textTheme.bodyMedium?.copyWith(
            color: colors.onBackground.withAlpha(150),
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
        Expanded(child: _buildSyncOption(colors)),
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
        _buildSyncOption(colors),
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
              dropdownColor: colors.surface,
              style: TextStyle(color: colors.onSurface),
              items: _degreeItems,
              onChanged: (v) {
                _selectedDegree = v;
                _updateCourses();
                _updateUser();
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
              dropdownColor: colors.surface,
              style: TextStyle(color: colors.onSurface),
              items: _yearItems,
              onChanged: (v) {
                _selectedYear = v;
                _updateCourses();
                _updateUser();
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
                        _updateUser();
                        widget.onNext();
                      }
                    : null,
                style: ElevatedButton.styleFrom(
                  padding: const EdgeInsets.symmetric(vertical: 16),
                  backgroundColor: colors.primary,
                  foregroundColor: colors.onPrimary,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(8),
                  ),
                ),
                child: const Text('Continue', style: TextStyle(fontSize: 16)),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildSyncOption(ColorScheme colors) {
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
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(Icons.sync, size: 64, color: colors.primary.withAlpha(175)),
            const SizedBox(height: 24),
            Text(
              'Quick Sync',
              style: theme.textTheme.titleMedium?.copyWith(
                fontWeight: FontWeight.bold,
                color: colors.onSurface,
              ),
            ),
            const SizedBox(height: 12),
            Text(
              'Automatically import your degree, year, and courses from Moodle',
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: 14,
                color: colors.onSurface.withAlpha(160),
              ),
            ),
            const SizedBox(height: 32),
            SizedBox(
              width: double.infinity,
              child: ElevatedButton.icon(
                onPressed: _isLoading ? null : _syncWithMoodle,
                icon: _isLoading
                    ? SizedBox(
                        width: 20,
                        height: 20,
                        child: CircularProgressIndicator(
                          strokeWidth: 2,
                          valueColor: AlwaysStoppedAnimation(colors.onPrimary),
                        ),
                      )
                    : Icon(
                        Icons.cloud_download_outlined,
                        color: colors.onPrimary,
                      ),
                label: Text(
                  _isLoading ? 'Syncing...' : 'Sync with Moodle',
                  style: TextStyle(fontSize: 16, color: colors.onPrimary),
                ),
                style: ElevatedButton.styleFrom(
                  padding: const EdgeInsets.symmetric(vertical: 16),
                  backgroundColor: colors.primary,
                  foregroundColor: colors.onPrimary,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(8),
                  ),
                  disabledBackgroundColor: colors.primary.withAlpha(100),
                  disabledForegroundColor: colors.onPrimary.withAlpha(150),
                ),
              ),
            ),

            const SizedBox(height: 16),
            Text(
              'This will overwrite any manually entered data',
              style: TextStyle(
                fontSize: 12,
                color: colors.onSurface.withAlpha(140),
                fontStyle: FontStyle.italic,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

import 'package:flutter/material.dart';
import 'package:dcu_groups/models/user.dart';

class StudyStep extends StatefulWidget {
  final User user;
  final VoidCallback onNext;

  const StudyStep({super.key, required this.user, required this.onNext});

  @override
  State<StudyStep> createState() => _StudyStepState();
}

class _StudyStepState extends State<StudyStep> {
  StudyStyle? _selectedStyle;
  double _focus = 0.5;
  double _collaboration = 0.5;
  double _urgency = 0.5;

  Set<Weekday> _selectedDays = {};
  int _startHour = 8;
  int _endHour = 17;

  @override
  void initState() {
    super.initState();
    final study = widget.user.study;
    _selectedStyle = study.style;
    _focus = study.focus;
    _collaboration = study.collaboration;
    _urgency = study.urgency;
    _selectedDays = study.availability.days.toSet();
    _startHour = study.availability.timeRange.startHour;
    _endHour = study.availability.timeRange.endHour;
  }

  void _updateUser() {
    widget.user.study = StudyProfile(
      style: _selectedStyle ?? StudyStyle.solo,
      focus: _focus,
      collaboration: _collaboration,
      urgency: _urgency,
      availability: Availability(
        days: _selectedDays.toList(),
        timeRange: TimeRange(startHour: _startHour, endHour: _endHour),
      ),
    );
  }

  bool get _isValid => _selectedStyle != null;

  String _getSliderLabel(double value) {
    final percentage = (value * 100).round();
    if (percentage < 33) return 'Low';
    if (percentage < 67) return 'Medium';
    return 'High';
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final isWide = MediaQuery.of(context).size.width > 600;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Study Preferences',
          style: theme.textTheme.headlineSmall?.copyWith(
            fontWeight: FontWeight.bold,
            color: colors.onSurface,
          ),
        ),
        const SizedBox(height: 8),
        Text(
          'Help us match you with compatible study partners',
          style: theme.textTheme.bodyMedium?.copyWith(
            color: colors.onSurface.withAlpha(160),
          ),
        ),
        const SizedBox(height: 32),
        Expanded(
          child: SingleChildScrollView(
            child: Column(
              children: [
                Card(
                  color: colors.surface,
                  elevation: 0,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                    side: BorderSide(color: colors.onSurface.withAlpha(30)),
                  ),
                  child: Padding(
                    padding: EdgeInsets.all(isWide ? 32 : 24),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Icon(Icons.school_outlined, color: colors.primary),
                            const SizedBox(width: 8),
                            Text(
                              'Study Style',
                              style: theme.textTheme.titleMedium?.copyWith(
                                fontWeight: FontWeight.bold,
                                color: colors.onSurface,
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 20),
                        DropdownButtonFormField<StudyStyle>(
                          initialValue: _selectedStyle,
                          decoration: InputDecoration(
                            labelText: 'Preferred Study Mode',
                            hintText: 'Select your study style',
                            border: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(8),
                            ),
                            prefixIcon: Icon(
                              Icons.psychology_outlined,
                              color: colors.primary,
                            ),
                          ),
                          dropdownColor: colors.surface,
                          style: TextStyle(color: colors.onSurface),
                          items: StudyStyle.values
                              .map(
                                (s) => DropdownMenuItem(
                                  value: s,
                                  child: Text(
                                    s.name[0].toUpperCase() +
                                        s.name.substring(1),
                                    style: TextStyle(color: colors.onSurface),
                                  ),
                                ),
                              )
                              .toList(),
                          onChanged: (v) => setState(() {
                            _selectedStyle = v;
                            _updateUser();
                          }),
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 24),

                Card(
                  color: colors.surface,
                  elevation: 0,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                    side: BorderSide(color: colors.onSurface.withAlpha(30)),
                  ),
                  child: Padding(
                    padding: EdgeInsets.all(isWide ? 32 : 24),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Icon(Icons.tune_outlined, color: colors.primary),
                            const SizedBox(width: 8),
                            Text(
                              'Study Characteristics',
                              style: theme.textTheme.titleMedium?.copyWith(
                                fontWeight: FontWeight.bold,
                                color: colors.onSurface,
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 24),
                        _buildEnhancedSlider(
                          'Focus Level',
                          _focus,
                          (v) {
                            setState(() {
                              _focus = v;
                              _updateUser();
                            });
                          },
                          'How concentrated are your study sessions?',
                          Icons.center_focus_strong_outlined,
                          colors,
                        ),
                        const SizedBox(height: 20),
                        _buildEnhancedSlider(
                          'Collaboration',
                          _collaboration,
                          (v) {
                            setState(() {
                              _collaboration = v;
                              _updateUser();
                            });
                          },
                          'How much do you prefer group work?',
                          Icons.people_outline,
                          colors,
                        ),
                        const SizedBox(height: 20),
                        _buildEnhancedSlider(
                          'Urgency',
                          _urgency,
                          (v) {
                            setState(() {
                              _urgency = v;
                              _updateUser();
                            });
                          },
                          'How do you approach deadlines?',
                          Icons.schedule_outlined,
                          colors,
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 24),

                Card(
                  color: colors.surface,
                  elevation: 0,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                    side: BorderSide(color: colors.onSurface.withAlpha(30)),
                  ),
                  child: Padding(
                    padding: EdgeInsets.all(isWide ? 32 : 24),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Icon(
                              Icons.calendar_today_outlined,
                              color: colors.primary,
                            ),
                            const SizedBox(width: 8),
                            Text(
                              'Availability',
                              style: theme.textTheme.titleMedium?.copyWith(
                                fontWeight: FontWeight.bold,
                                color: colors.onSurface,
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 20),
                        Text(
                          'Select your available days',
                          style: theme.textTheme.bodyMedium?.copyWith(
                            fontWeight: FontWeight.w500,
                            color: colors.onSurface,
                          ),
                        ),
                        const SizedBox(height: 12),
                        Wrap(
                          spacing: 8,
                          runSpacing: 8,
                          children: Weekday.values.map((d) {
                            final selected = _selectedDays.contains(d);
                            return FilterChip(
                              label: Text(
                                d.name.substring(0, 3).toUpperCase(),
                                style: TextStyle(
                                  fontWeight: FontWeight.w500,
                                  color: selected
                                      ? colors.onPrimary
                                      : colors.onSurface,
                                ),
                              ),
                              selected: selected,
                              onSelected: (val) => setState(() {
                                if (val) {
                                  _selectedDays.add(d);
                                } else {
                                  _selectedDays.remove(d);
                                }
                                _updateUser();
                              }),
                              selectedColor: colors.primary,
                              checkmarkColor: colors.onPrimary,
                              backgroundColor: colors.surfaceContainerHighest,
                            );
                          }).toList(),
                        ),

                        const SizedBox(height: 24),
                        Text(
                          'Preferred study hours',
                          style: theme.textTheme.bodyMedium?.copyWith(
                            fontWeight: FontWeight.w500,
                            color: colors.onSurface,
                          ),
                        ),
                        const SizedBox(height: 12),
                        Row(
                          children: [
                            Expanded(
                              child: DropdownButtonFormField<int>(
                                initialValue: _startHour,
                                decoration: InputDecoration(
                                  labelText: 'Start Time',
                                  border: OutlineInputBorder(
                                    borderRadius: BorderRadius.circular(8),
                                  ),
                                  prefixIcon: Icon(
                                    Icons.access_time_outlined,
                                    color: colors.primary,
                                  ),
                                ),
                                dropdownColor: colors.surface,
                                style: TextStyle(color: colors.onSurface),
                                items: List.generate(24, (i) => i)
                                    .map(
                                      (h) => DropdownMenuItem(
                                        value: h,
                                        child: Text(
                                          _formatHour(h),
                                          style: TextStyle(
                                            color: colors.onSurface,
                                          ),
                                        ),
                                      ),
                                    )
                                    .toList(),
                                onChanged: (v) => setState(() {
                                  _startHour = v ?? 8;
                                  _updateUser();
                                }),
                              ),
                            ),
                            const SizedBox(width: 16),
                            Expanded(
                              child: DropdownButtonFormField<int>(
                                initialValue: _endHour,
                                decoration: InputDecoration(
                                  labelText: 'End Time',
                                  border: OutlineInputBorder(
                                    borderRadius: BorderRadius.circular(8),
                                  ),
                                  prefixIcon: Icon(
                                    Icons.access_time_filled_outlined,
                                    color: colors.primary,
                                  ),
                                ),
                                dropdownColor: colors.surface,
                                style: TextStyle(color: colors.onSurface),
                                items: List.generate(24, (i) => i + 1)
                                    .map(
                                      (h) => DropdownMenuItem(
                                        value: h,
                                        child: Text(
                                          _formatHour(h),
                                          style: TextStyle(
                                            color: colors.onSurface,
                                          ),
                                        ),
                                      ),
                                    )
                                    .toList(),
                                onChanged: (v) => setState(() {
                                  _endHour = v ?? 17;
                                  _updateUser();
                                }),
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 24),
        SizedBox(
          width: double.infinity,
          child: ElevatedButton(
            onPressed: _isValid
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
    );
  }

  Widget _buildEnhancedSlider(
    String label,
    double value,
    ValueChanged<double> onChanged,
    String description,
    IconData icon,
    ColorScheme colors,
  ) {
    final percentage = (value * 100).round();
    final levelLabel = _getSliderLabel(value);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Icon(icon, size: 20, color: colors.onSurfaceVariant),
            const SizedBox(width: 8),
            Text(
              label,
              style: TextStyle(
                fontSize: 15,
                fontWeight: FontWeight.w600,
                color: colors.onSurface,
              ),
            ),
          ],
        ),
        const SizedBox(height: 4),
        Text(
          description,
          style: TextStyle(fontSize: 13, color: colors.onSurfaceVariant),
        ),
        const SizedBox(height: 12),
        Row(
          children: [
            Expanded(
              child: SliderTheme(
                data: SliderThemeData(
                  activeTrackColor: colors.primary,
                  inactiveTrackColor: colors.primary.withAlpha(80),
                  thumbColor: colors.primary,
                  overlayColor: colors.primary.withAlpha(50),
                  valueIndicatorColor: colors.primary,
                  trackHeight: 4,
                ),
                child: Slider(
                  value: value,
                  onChanged: onChanged,
                  min: 0,
                  max: 1,
                  divisions: 10,
                  label: '$percentage%',
                ),
              ),
            ),
            const SizedBox(width: 16),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
              decoration: BoxDecoration(
                color: colors.primary.withAlpha(50),
                borderRadius: BorderRadius.circular(6),
                border: Border.all(color: colors.primary.withAlpha(100)),
              ),
              child: Text(
                levelLabel,
                style: TextStyle(
                  fontWeight: FontWeight.bold,
                  fontSize: 12,
                  color: colors.primary,
                ),
              ),
            ),
          ],
        ),
      ],
    );
  }

  String _formatHour(int hour) {
    if (hour == 0) return '12:00 AM';
    if (hour < 12) return '$hour:00 AM';
    if (hour == 12) return '12:00 PM';
    return '${hour - 12}:00 PM';
  }
}

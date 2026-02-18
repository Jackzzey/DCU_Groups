import 'package:flutter/material.dart';
import 'package:dcu_groups/services/db/models/models.dart';
import 'package:dcu_groups/flows/user_setup/user_notifier.dart';

class StudyStep extends StatefulWidget {
  final UserNotifier userNotifier;
  final VoidCallback onNext;

  const StudyStep({
    super.key,
    required this.userNotifier,
    required this.onNext,
  });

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

  void _syncFromUser(UserModel user) {
    if(user.study == null) return;
    final study = user.study!;
    setState(() {
      _selectedStyle = study.style;
      _focus = study.focus;
      _collaboration = study.collaboration;
      _urgency = study.urgency;
      _selectedDays = study.availability.days.toSet();
      _startHour = study.availability.timeRange.startHour;
      _endHour = study.availability.timeRange.endHour;
    });
  }

  void _commitUser() {
    if (widget.userNotifier.user == null) return;

    widget.userNotifier.updateUser((UserModel user) {
      user.study = StudyProfile(
        style: _selectedStyle ?? StudyStyle.solo,
        focus: _focus,
        collaboration: _collaboration,
        urgency: _urgency,
        availability: Availability(
          days: _selectedDays.toList(),
          timeRange: TimeRange(startHour: _startHour, endHour: _endHour),
        ),
      );
      return user;
    });
  }

  bool get _isValid => _selectedStyle != null && _endHour > _startHour;

  String _getSliderLabel(double value) {
    final pct = (value * 100).round();
    if (pct < 33) return 'Low';
    if (pct < 67) return 'Medium';
    return 'High';
  }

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
                _buildStyleCard(theme, colors, isWide),
                const SizedBox(height: 24),
                _buildSlidersCard(theme, colors, isWide),
                const SizedBox(height: 24),
                _buildAvailabilityCard(theme, colors, isWide),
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
                    _commitUser();
                    widget.onNext();
                  }
                : null,
            child: const Text('Continue'),
          ),
        ),
      ],
    );
  }

  Widget _buildStyleCard(ThemeData theme, ColorScheme colors, bool isWide) {
    return Card(
      elevation: 0,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12),
        side: BorderSide(color: colors.onSurface.withAlpha(30)),
      ),
      child: Padding(
        padding: EdgeInsets.all(isWide ? 32 : 24),
        child: DropdownButtonFormField<StudyStyle>(
          initialValue: _selectedStyle,
          decoration: const InputDecoration(labelText: 'Study Style'),
          items: StudyStyle.values
              .map(
                (s) => DropdownMenuItem(
                  value: s,
                  child: Text(s.name[0].toUpperCase() + s.name.substring(1)),
                ),
              )
              .toList(),
          onChanged: (v) {
            setState(() => _selectedStyle = v);
            _commitUser();
          },
        ),
      ),
    );
  }

  Widget _buildSlidersCard(ThemeData theme, ColorScheme colors, bool isWide) {
    return Card(
      elevation: 0,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12),
        side: BorderSide(color: colors.onSurface.withAlpha(30)),
      ),
      child: Padding(
        padding: EdgeInsets.all(isWide ? 32 : 24),
        child: Column(
          children: [
            _buildSlider('Focus', _focus, (v) {
              setState(() => _focus = v);
              _commitUser();
            }),
            _buildSlider('Collaboration', _collaboration, (v) {
              setState(() => _collaboration = v);
              _commitUser();
            }),
            _buildSlider('Urgency', _urgency, (v) {
              setState(() => _urgency = v);
              _commitUser();
            }),
          ],
        ),
      ),
    );
  }

  Widget _buildAvailabilityCard(
    ThemeData theme,
    ColorScheme colors,
    bool isWide,
  ) {
    return Card(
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
            Wrap(
              spacing: 8,
              children: Weekday.values.map((d) {
                final selected = _selectedDays.contains(d);
                return FilterChip(
                  label: Text(d.name.substring(0, 3).toUpperCase()),
                  selected: selected,
                  onSelected: (v) {
                    setState(() {
                      v ? _selectedDays.add(d) : _selectedDays.remove(d);
                    });
                    _commitUser();
                  },
                );
              }).toList(),
            ),
            const SizedBox(height: 16),
            Row(
              children: [
                Expanded(
                  child: DropdownButtonFormField<int>(
                    initialValue: _startHour,
                    items: List.generate(
                      23,
                      (i) => DropdownMenuItem(
                        value: i,
                        child: Text(_formatHour(i)),
                      ),
                    ),
                    onChanged: (v) {
                      setState(() {
                        _startHour = v!;
                        if (_endHour <= _startHour) _endHour = _startHour + 1;
                      });
                      _commitUser();
                    },
                    decoration: const InputDecoration(labelText: 'Start'),
                  ),
                ),
                const SizedBox(width: 16),
                Expanded(
                  child: DropdownButtonFormField<int>(
                    initialValue: _endHour,
                    items: List.generate(
                      23,
                      (i) => DropdownMenuItem(
                        value: i + 1,
                        child: Text(_formatHour(i + 1)),
                      ),
                    ),
                    onChanged: (v) {
                      setState(() => _endHour = v!);
                      _commitUser();
                    },
                    decoration: const InputDecoration(labelText: 'End'),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildSlider(
    String label,
    double value,
    ValueChanged<double> onChanged,
  ) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label),
        Slider(
          value: value,
          onChanged: onChanged,
          divisions: 10,
          label: _getSliderLabel(value),
        ),
      ],
    );
  }

  String _formatHour(int h) {
    if (h == 0) return '12 AM';
    if (h < 12) return '$h AM';
    if (h == 12) return '12 PM';
    return '${h - 12} PM';
  }
}

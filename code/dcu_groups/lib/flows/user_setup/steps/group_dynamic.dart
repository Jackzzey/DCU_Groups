import 'package:flutter/material.dart';
import 'package:dcu_groups/services/db/models/models.dart';
import 'package:dcu_groups/flows/user_setup/user_notifier.dart';

class GroupDynamicStep extends StatefulWidget {
  final UserNotifier userNotifier;
  final VoidCallback onNext;

  const GroupDynamicStep({
    super.key,
    required this.userNotifier,
    required this.onNext,
  });

  @override
  State<GroupDynamicStep> createState() => _GroupDynamicStepState();
}

class _GroupDynamicStepState extends State<GroupDynamicStep> {
  double _leadership = 0.5;
  double _collaboration = 0.5;
  double _creativity = 0.5;
  double _reliability = 0.5;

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
    if(user.groupDynamic == null) return;
    final roles = user.groupDynamic!;
    setState(() {
      _leadership = roles.leadership;
      _collaboration = roles.collaboration;
      _creativity = roles.creativity;
      _reliability = roles.reliability;
    });
  }

  void _commitUser() {
    if (widget.userNotifier.user == null) return;

    widget.userNotifier.updateUser((UserModel user) {
      user.groupDynamic = GroupRoleProfile(
        leadership: _leadership,
        collaboration: _collaboration,
        creativity: _creativity,
        reliability: _reliability,
      );
      return user;
    });
  }

  String _getSliderLabel(double value) {
    final percentage = (value * 100).round();
    if (percentage < 33) return 'Low';
    if (percentage < 67) return 'Medium';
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
          'Group Dynamics',
          style: theme.textTheme.headlineSmall?.copyWith(
            fontWeight: FontWeight.bold,
            color: colors.onSurface,
          ),
        ),
        const SizedBox(height: 8),
        Text(
          'Define how you work in groups to help match compatible collaborators',
          style: theme.textTheme.bodyMedium?.copyWith(
            color: colors.onSurface.withAlpha(160),
          ),
        ),
        const SizedBox(height: 32),
        Expanded(
          child: SingleChildScrollView(
            child: Card(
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
                    _buildSlider(
                      'Leadership',
                      _leadership,
                      (v) => setState(() {
                        _leadership = v;
                        _commitUser();
                      }),
                      colors,
                    ),
                    const SizedBox(height: 20),
                    _buildSlider(
                      'Collaboration',
                      _collaboration,
                      (v) => setState(() {
                        _collaboration = v;
                        _commitUser();
                      }),
                      colors,
                    ),
                    const SizedBox(height: 20),
                    _buildSlider(
                      'Creativity',
                      _creativity,
                      (v) => setState(() {
                        _creativity = v;
                        _commitUser();
                      }),
                      colors,
                    ),
                    const SizedBox(height: 20),
                    _buildSlider(
                      'Reliability',
                      _reliability,
                      (v) => setState(() {
                        _reliability = v;
                        _commitUser();
                      }),
                      colors,
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
        const SizedBox(height: 24),
        SizedBox(
          width: double.infinity,
          child: ElevatedButton(
            onPressed: () {
              _commitUser();
              widget.onNext();
            },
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

  Widget _buildSlider(
    String label,
    double value,
    ValueChanged<double> onChanged,
    ColorScheme colors,
  ) {
    final percentage = (value * 100).round();
    final levelLabel = _getSliderLabel(value);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: TextStyle(
            fontWeight: FontWeight.w600,
            color: colors.onSurface,
          ),
        ),
        const SizedBox(height: 4),
        Row(
          children: [
            Expanded(
              child: Slider(
                value: value,
                min: 0,
                max: 1,
                divisions: 10,
                label: '$percentage%',
                onChanged: onChanged,
                activeColor: colors.primary,
                inactiveColor: colors.primary.withAlpha(80),
              ),
            ),
            const SizedBox(width: 12),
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
                  color: colors.primary,
                  fontSize: 12,
                ),
              ),
            ),
          ],
        ),
      ],
    );
  }
}

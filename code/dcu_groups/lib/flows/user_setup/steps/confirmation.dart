import 'package:flutter/material.dart';
import 'package:dcu_groups/models/user.dart';

class ConfirmationStep extends StatelessWidget {
  final User user;
  final Function(BuildContext context) onNext;

  const ConfirmationStep({super.key, required this.user, required this.onNext});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final textStyle = theme.textTheme.bodyMedium;

    Widget buildTraitRow(String label, double value) {
      final percent = (value * 100).round();
      return Padding(
        padding: const EdgeInsets.symmetric(vertical: 4),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(label, style: textStyle),
            Text(
              '$percent%',
              style: textStyle?.copyWith(fontWeight: FontWeight.bold),
            ),
          ],
        ),
      );
    }

    return SingleChildScrollView(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Confirm Your Details',
            style: theme.textTheme.headlineSmall?.copyWith(
              fontWeight: FontWeight.bold,
              color: colors.onSurface,
            ),
          ),
          const SizedBox(height: 16),

          // Identity
          Text(
            'Identity',
            style: theme.textTheme.titleMedium?.copyWith(
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 8),
          Text('Name: ${user.displayName}', style: textStyle),
          Text('Age: ${user.age}', style: textStyle),
          if (user.pronouns != null)
            Text('Pronouns: ${user.pronouns}', style: textStyle),
          if (user.bio != null) Text('Bio: ${user.bio}', style: textStyle),
          const SizedBox(height: 16),

          // Academic
          Text(
            'Academic',
            style: theme.textTheme.titleMedium?.copyWith(
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 8),
          Text('Degree: ${user.academic.degree}', style: textStyle),
          Text('Year: ${user.academic.year}', style: textStyle),
          if (user.academic.courses.isNotEmpty) ...[
            const SizedBox(height: 4),
            Text('Courses:', style: textStyle),
            ...user.academic.courses.map(
              (c) => Text(
                '${c.code} - ${c.name} (${c.semester})',
                style: textStyle,
              ),
            ),
          ],
          const SizedBox(height: 16),

          // Study
          Text(
            'Study Preferences',
            style: theme.textTheme.titleMedium?.copyWith(
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            'Style: ${user.study.style.name[0].toUpperCase() + user.study.style.name.substring(1)}',
            style: textStyle,
          ),
          buildTraitRow('Focus', user.study.focus),
          buildTraitRow('Collaboration', user.study.collaboration),
          buildTraitRow('Urgency', user.study.urgency),
          if (user.study.availability.days.isNotEmpty)
            Text(
              'Available: ${user.study.availability.days.map((d) => d.name.substring(0, 3).toUpperCase()).join(', ')}',
              style: textStyle,
            ),
          const SizedBox(height: 16),

          // Group Dynamics
          Text(
            'Group Dynamics',
            style: theme.textTheme.titleMedium?.copyWith(
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 8),
          buildTraitRow('Leadership', user.groupDynamic.leadership),
          buildTraitRow('Collaboration', user.groupDynamic.collaboration),
          buildTraitRow('Creativity', user.groupDynamic.creativity),
          buildTraitRow('Reliability', user.groupDynamic.reliability),

          const SizedBox(height: 32),
          SizedBox(
            width: double.infinity,
            child: ElevatedButton(
              onPressed: () => onNext(context),
              style: ElevatedButton.styleFrom(
                padding: const EdgeInsets.symmetric(vertical: 16),
                backgroundColor: colors.primary,
                foregroundColor: colors.onPrimary,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(8),
                ),
              ),
              child: const Text(
                'Confirm & Submit',
                style: TextStyle(fontSize: 16),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

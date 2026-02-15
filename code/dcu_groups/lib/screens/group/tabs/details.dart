import 'package:flutter/material.dart';
import 'package:dcu_groups/services/db/models/models.dart';

class DetailsTab extends StatelessWidget {
  final Group group;

  const DetailsTab({super.key, required this.group});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;

    return SingleChildScrollView(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _infoCard(
            context,
            title: 'Group Information',
            children: [
              _infoRow(context, 'Type', group.type.displayName),
              const Divider(height: 24),
              _infoRow(context, 'Member Limit', '${group.memberLimit}'),
              const Divider(height: 24),
              _infoRow(context, 'Current Members', '${group.memberCount}'),
              const Divider(height: 24),
              _infoRow(context, 'Available Slots', '${group.availableSlots}'),
              if (group.moodleGroupingId != null) ...[
                const Divider(height: 24),
                _infoRow(context, 'Moodle Grouping ID', '${group.moodleGroupingId}'),
              ],
              if (group.moodleId != null) ...[
                const Divider(height: 24),
                _infoRow(context, 'Moodle ID', '${group.moodleId}'),
              ],
            ],
          ),
          if (group.categories.isNotEmpty) ...[
            const SizedBox(height: 16),
            _infoCard(
              context,
              title: 'Categories',
              children: group.categories.map((category) {
                return Padding(
                  padding: const EdgeInsets.only(bottom: 12),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Icon(Icons.label, size: 20, color: colorScheme.primary),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              category.name,
                              style: theme.textTheme.titleSmall?.copyWith(
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                            if (category.description.isNotEmpty) ...[
                              const SizedBox(height: 4),
                              Text(
                                category.description,
                                style: theme.textTheme.bodySmall?.copyWith(
                                  color: colorScheme.onSurfaceVariant,
                                ),
                              ),
                            ],
                          ],
                        ),
                      ),
                    ],
                  ),
                );
              }).toList(),
            ),
          ],
        ],
      ),
    );
  }

  Widget _infoCard(BuildContext context, {required String title, required List<Widget> children}) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;

    return Card(
      elevation: 0,
      color: colorScheme.surfaceContainerHighest.withAlpha(85),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12),
        side: BorderSide(color: colorScheme.outlineVariant),
      ),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              title,
              style: theme.textTheme.titleMedium?.copyWith(
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 16),
            ...children,
          ],
        ),
      ),
    );
  }

  Widget _infoRow(BuildContext context, String label, String value) {
    final theme = Theme.of(context);

    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(
          label,
          style: theme.textTheme.bodyMedium?.copyWith(
            fontWeight: FontWeight.w500,
          ),
        ),
        Text(
          value,
          style: theme.textTheme.bodyMedium?.copyWith(
            fontWeight: FontWeight.bold,
          ),
        ),
      ],
    );
  }
}
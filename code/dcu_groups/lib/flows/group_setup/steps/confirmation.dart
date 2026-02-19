import 'package:flutter/material.dart';
import 'package:dcu_groups/flows/group_setup/group_notifier.dart';

class ConfirmationStep extends StatelessWidget {
  final GroupNotifier notifier;
  final VoidCallback onBack;
  final Future<void> Function() onConfirm;
  final bool isEditMode;

  const ConfirmationStep({
    super.key,
    required this.notifier,
    required this.onBack,
    required this.onConfirm,
    this.isEditMode = false,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;

    final group = notifier.group;
    final selectedUsers = notifier.tempSelectedUsers;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          isEditMode ? 'Review Changes' : 'Review Group',
          style: theme.textTheme.headlineSmall?.copyWith(
            fontWeight: FontWeight.bold,
          ),
        ),
        const SizedBox(height: 8),
        Text(
          isEditMode
              ? 'Double check the changes before updating your group.'
              : 'Double check the details before creating your group.',
          style: theme.textTheme.bodyMedium?.copyWith(
            color: colors.onSurface.withAlpha(160),
          ),
        ),
        const SizedBox(height: 24),

        Card(
          elevation: 0,
          color: colors.surfaceContainerHighest.withAlpha(85),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
            side: BorderSide(color: colors.outlineVariant),
          ),
          child: Padding(
            padding: const EdgeInsets.all(16.0),
            child: Column(
              children: [
                _buildInfoRow(
                  context,
                  Icons.group,
                  'Name',
                  group?.name ?? 'Unnamed Group',
                ),
                const Divider(height: 24),
                _buildInfoRow(
                  context,
                  Icons.category,
                  'Type',
                  group?.type.displayName ?? 'Regular',
                ),
                const Divider(height: 24),
                _buildInfoRow(
                  context,
                  Icons.account_tree,
                  'Moodle ID',
                  group?.moodleGroupingId?.toString() ?? 'None',
                ),
                if (group?.categories.isNotEmpty ?? false) ...[
                  const Divider(height: 24),
                  _buildInfoRow(
                    context,
                    Icons.label,
                    'Categories',
                    group!.categories.map((c) => c.name).join(', '),
                  ),
                ],
              ],
            ),
          ),
        ),

        const SizedBox(height: 24),

        Text(
          isEditMode
              ? 'Members to Add (${selectedUsers.length})'
              : 'Members (${selectedUsers.length})',
          style: theme.textTheme.titleMedium?.copyWith(
            fontWeight: FontWeight.bold,
          ),
        ),
        const SizedBox(height: 12),

        Expanded(
          child: selectedUsers.isEmpty
              ? Center(
                  child: Text(
                    isEditMode
                        ? 'No new members to add.'
                        : 'No members added yet.',
                    style: TextStyle(color: colors.onSurface.withAlpha(128)),
                  ),
                )
              : ListView.builder(
                  itemCount: selectedUsers.length,
                  itemBuilder: (context, index) {
                    final user = selectedUsers[index];
                    return ListTile(
                      contentPadding: EdgeInsets.zero,
                      leading: CircleAvatar(
                        backgroundColor: colors.primaryContainer,
                        child: Text(
                          (user.displayName.isNotEmpty)
                              ? user.displayName[0].toUpperCase()
                              : '?',
                          style: TextStyle(color: colors.onPrimaryContainer),
                        ),
                      ),
                      title: Text(user.displayName),
                      subtitle: Text(
                        isEditMode ? 'Will be added' : 'Pending Invitation',
                      ),
                    );
                  },
                ),
        ),

        const SizedBox(height: 16),

        Row(
          children: [
            Expanded(
              child: OutlinedButton(
                onPressed: onBack,
                style: OutlinedButton.styleFrom(
                  padding: const EdgeInsets.symmetric(vertical: 16),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                ),
                child: const Text('Back'),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: ElevatedButton(
                onPressed: onConfirm,
                style: ElevatedButton.styleFrom(
                  backgroundColor: colors.primary,
                  foregroundColor: colors.onPrimary,
                  padding: const EdgeInsets.symmetric(vertical: 16),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                ),
                child: Text(isEditMode ? 'Update Group' : 'Create Group'),
              ),
            ),
          ],
        ),
      ],
    );
  }

  Widget _buildInfoRow(
    BuildContext context,
    IconData icon,
    String label,
    String value,
  ) {
    return Row(
      children: [
        Icon(icon, size: 20, color: Theme.of(context).colorScheme.primary),
        const SizedBox(width: 12),
        Text('$label:', style: const TextStyle(fontWeight: FontWeight.w500)),
        const SizedBox(width: 8),
        Expanded(
          child: Text(
            value,
            textAlign: TextAlign.right,
            style: const TextStyle(fontWeight: FontWeight.bold),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
        ),
      ],
    );
  }
}
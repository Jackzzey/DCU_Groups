import 'package:flutter/material.dart';
import 'package:dcu_groups/services/db/models/models.dart';

class MembersTab extends StatelessWidget {
  final Group group;
  final VoidCallback? onAddMember;

  const MembersTab({super.key, required this.group, this.onAddMember});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;

    if (group.members.isEmpty) {
      return Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              Icons.people_outline,
              size: 64,
              color: colorScheme.onSurfaceVariant,
            ),
            const SizedBox(height: 16),
            Text(
              'No members yet',
              style: theme.textTheme.titleMedium?.copyWith(
                color: colorScheme.onSurface,
              ),
            ),
            if (onAddMember != null) ...[
              const SizedBox(height: 16),
              FilledButton.icon(
                onPressed: onAddMember,
                icon: const Icon(Icons.person_add),
                label: const Text('Invite Members'),
              ),
            ],
          ],
        ),
      );
    }

    return ListView.builder(
      padding: const EdgeInsets.all(16),
      itemCount: group.members.length,
      itemBuilder: (context, index) {
        final member = group.members[index];
        return Card(
          elevation: 0,
          color: colorScheme.surfaceContainerLow,
          margin: const EdgeInsets.only(bottom: 8),
          child: ListTile(
            leading: CircleAvatar(
              backgroundColor: colorScheme.primaryContainer,
              child: Text(
                member.userDisplayName.isNotEmpty
                    ? member.userDisplayName[0].toUpperCase()
                    : '?',
                style: TextStyle(color: colorScheme.onPrimaryContainer),
              ),
            ),
            title: Text(
              member.userDisplayName.isNotEmpty
                  ? member.userDisplayName
                  : 'Unknown User',
              style: const TextStyle(fontWeight: FontWeight.w500),
            ),
            subtitle: Text(
              member.role,
              style: TextStyle(color: colorScheme.onSurfaceVariant),
            ),
            trailing: member.isLeader
                ? Tooltip(
                    message: 'Group Leader',
                    child: Icon(
                      Icons.stars_rounded,
                      color: colorScheme.primary,
                    ),
                  )
                : null,
          ),
        );
      },
    );
  }
}

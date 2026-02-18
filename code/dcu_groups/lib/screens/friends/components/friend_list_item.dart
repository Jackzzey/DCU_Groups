import 'package:dcu_groups/services/db/models/models_user.dart';
import 'package:flutter/material.dart';

class FriendListItem extends StatelessWidget {
  final Friend friend;
  final VoidCallback onRemove;

  const FriendListItem({
    super.key,
    required this.friend,
    required this.onRemove,
  });

  String _getInitials(String displayName) {
    if (displayName.isEmpty) return '?';
    final names = displayName.trim().split(' ');
    if (names.length >= 2) {
      return '${names[0][0]}${names[names.length - 1][0]}'.toUpperCase();
    }
    return displayName[0].toUpperCase();
  }

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;

    return ListTile(
      leading: CircleAvatar(
        backgroundColor: colorScheme.primaryContainer,
        radius: 20,
        child: Text(
          _getInitials(friend.displayName),
          style: TextStyle(
            fontSize: 14,
            color: colorScheme.onPrimaryContainer,
            fontWeight: FontWeight.w600,
          ),
        ),
      ),
      title: Text(friend.displayName),
      subtitle: friend.bio != null && friend.bio!.isNotEmpty
          ? Text(
              friend.bio!,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            )
          : friend.pronouns != null
              ? Text(friend.pronouns!)
              : null,
      trailing: IconButton(
        icon: Icon(Icons.person_remove, color: colorScheme.error),
        onPressed: onRemove,
        tooltip: 'Remove friend',
      ),
    );
  }
}

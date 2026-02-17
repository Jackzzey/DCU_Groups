import 'package:dcu_groups/services/db/models/models_user.dart';
import 'package:flutter/material.dart';

class UserSearchItem extends StatelessWidget {
  final UserSearch user;
  final VoidCallback onAdd;
  final bool isLoading;

  const UserSearchItem({
    super.key,
    required this.user,
    required this.onAdd,
    this.isLoading = false,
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
        backgroundColor: colorScheme.tertiaryContainer,
        radius: 20,
        child: Text(
          _getInitials(user.displayName),
          style: TextStyle(
            fontSize: 14,
            color: colorScheme.onTertiaryContainer,
            fontWeight: FontWeight.w600,
          ),
        ),
      ),
      title: Text(user.displayName),
      trailing: isLoading
          ? const SizedBox(
              width: 20,
              height: 20,
              child: CircularProgressIndicator(strokeWidth: 2),
            )
          : TextButton.icon(
              onPressed: onAdd,
              icon: const Icon(Icons.person_add, size: 18),
              label: const Text('Add'),
            ),
    );
  }
}

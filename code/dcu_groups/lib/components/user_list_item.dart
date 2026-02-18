import 'package:dcu_groups/flows/group_setup/group_notifier.dart';
import 'package:dcu_groups/services/db/models/models.dart';
import 'package:flutter/material.dart';

class UserListItem extends StatefulWidget {
  final Membership member;
  GroupNotifier? notifier;
  UserListItem({super.key, required this.member, this.notifier});

  @override
  State<UserListItem> createState() => _UserListItemState();
}

class _UserListItemState extends State<UserListItem> {
  String _getInitials(String? displayName) {
    if (displayName == null || displayName.isEmpty) return '?';
    final names = displayName.trim().split(' ');
    if (names.length >= 2) {
      return '${names[0][0]}${names[1][0]}'.toUpperCase();
    }
    return displayName[0].toUpperCase();
  }

  void _removeExistingMember(Membership member) {
    if (member.isLeader) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Cannot remove the group leader'),
          backgroundColor: Colors.red,
        ),
      );
      return;
    }

    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Remove Member'),
        content: Text(
          'Are you sure you want to remove ${member.userDisplayName} from this group?',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () {
              widget.notifier!.removeMember(member.userId);
              Navigator.pop(context);
            },
            style: TextButton.styleFrom(foregroundColor: Colors.red),
            child: const Text('Remove'),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    return ListTile(
      dense: true,
      leading: CircleAvatar(
        backgroundColor: colorScheme.primaryContainer,
        radius: 16,
        child: Text(
          _getInitials(widget.member.userDisplayName),
          style: TextStyle(fontSize: 12, color: colorScheme.onPrimaryContainer),
        ),
      ),
      title: Text(widget.member.userDisplayName),
      subtitle: Text(widget.member.role),
      trailing: widget.member.isLeader && widget.notifier != null
          ? Icon(Icons.star, color: colorScheme.primary, size: 20)
          : IconButton(
              icon: Icon(Icons.remove_circle_outline, color: colorScheme.error),
              onPressed: () => _removeExistingMember(widget.member),
              iconSize: 20,
            ),
    );
  }
}

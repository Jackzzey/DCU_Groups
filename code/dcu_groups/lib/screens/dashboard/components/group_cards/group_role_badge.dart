import 'package:dcu_groups/models/group.dart';
import 'package:flutter/material.dart';

class GroupRoleBadge extends StatelessWidget {
  final GroupRole role;

  const GroupRoleBadge({super.key, required this.role});

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;

    final data = switch (role) {
      GroupRole.owner => (Icons.star, "Owner"),
      GroupRole.admin => (Icons.shield, "Admin"),
      GroupRole.member => (Icons.check_circle, "Member"),
    };

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        color: colorScheme.inversePrimary,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(data.$1, size: 14, color: colorScheme.onPrimaryContainer),
          const SizedBox(width: 4),
          Text(
            data.$2,
            style: TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w600,
              color: colorScheme.onPrimaryContainer,
            ),
          ),
        ],
      ),
    );
  }
}

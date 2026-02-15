import 'package:dcu_groups/services/db/models/models.dart';
import 'package:flutter/material.dart';

class GroupRoleBadge extends StatelessWidget {
  final GroupRole role;
  const GroupRoleBadge({super.key, required this.role});

  @override
  Widget build(BuildContext context) {
    final data = switch (role) {
      GroupRole.owner => (Icons.construction, "Owner"),
      GroupRole.admin => (Icons.shield, "Admin"),
      GroupRole.member => (Icons.person_outline, "Member"),
    };

    return LayoutBuilder(
      builder: (context, constraints) {
        const iconSize = 12.0;
        const spacing = 4.0;
        const horizontalPadding = 8.0;
        final textStyle = TextStyle(fontSize: 12, fontWeight: FontWeight.w600);

        final painter = TextPainter(
          text: TextSpan(text: data.$2, style: textStyle),
          maxLines: 1,
          textDirection: TextDirection.ltr,
        )..layout();

        final requiredWidth =
            iconSize + spacing + painter.width + horizontalPadding * 2;
        final showText = constraints.maxWidth >= requiredWidth;

        if (showText) {
          return _GroupRoleBadgeFull(icon: data.$1, label: data.$2);
        } else {
          return _GroupRoleBadgeIcon(icon: data.$1);
        }
      },
    );
  }
}

class _GroupRoleBadgeFull extends StatelessWidget {
  final IconData icon;
  final String label;

  const _GroupRoleBadgeFull({required this.icon, required this.label});

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    const iconSize = 12.0;
    const spacing = 4.0;
    const horizontalPadding = 8.0;
    const verticalPadding = 4.0;
    const borderWidth = 1.5;
    final textStyle = TextStyle(fontSize: 12, fontWeight: FontWeight.w600);

    return FittedBox(
      fit: BoxFit.scaleDown,
      child: Material(
        color: Colors.transparent,
        child: Container(
          padding: const EdgeInsets.symmetric(
            horizontal: horizontalPadding - borderWidth,
            vertical: verticalPadding - borderWidth,
          ),
          decoration: BoxDecoration(
            color: colorScheme.inversePrimary,
            borderRadius: BorderRadius.circular(12),
            border: Border.all(
              color: colorScheme.primary.withAlpha(60),
              width: borderWidth,
            ),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(icon, size: iconSize, color: colorScheme.onPrimaryContainer),
              const SizedBox(width: spacing),
              Text(
                label,
                style: textStyle.copyWith(
                  color: colorScheme.onPrimaryContainer,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _GroupRoleBadgeIcon extends StatelessWidget {
  final IconData icon;

  const _GroupRoleBadgeIcon({required this.icon});

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    const iconSize = 12.0;
    const horizontalPadding = 8.0;
    const borderWidth = 1.5;
    const naturalHeight = iconSize + (horizontalPadding * 2);

    return FittedBox(
      fit: BoxFit.scaleDown,
      child: Material(
        color: Colors.transparent,
        child: SizedBox(
          width: naturalHeight,
          height: naturalHeight,
          child: Container(
            padding: const EdgeInsets.all(horizontalPadding - borderWidth),
            decoration: BoxDecoration(
              color: colorScheme.inversePrimary,
              shape: BoxShape.circle,
              border: Border.all(
                color: colorScheme.primary.withAlpha(60),
                width: borderWidth,
              ),
            ),
            child: Icon(
              icon,
              size: iconSize,
              color: colorScheme.onPrimaryContainer,
            ),
          ),
        ),
      ),
    );
  }
}

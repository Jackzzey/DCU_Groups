import 'package:dcu_groups/services/db/db.dart';
import 'package:dcu_groups/services/db/db_group.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

class CardActions extends StatelessWidget {
  final int currentSize;
  final int maxSize;
  final int groupId;
  final bool inGroup;
  VoidCallback? onLeave;

  CardActions({
    super.key,
    this.currentSize = 1,
    this.maxSize = 50,
    required this.groupId,
    required this.inGroup,
    this.onLeave,
  });

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        const iconSize = 14.0;
        const spacing = 4.0;
        const horizontalPadding = 8.0;
        const borderWidth = 1.5;
        final textStyle = const TextStyle(
          fontSize: 12,
          fontWeight: FontWeight.w600,
        );

        final painter = TextPainter(
          text: TextSpan(text: "$currentSize/$maxSize", style: textStyle),
          maxLines: 1,
          textDirection: TextDirection.ltr,
        )..layout();

        final requiredWidth =
            iconSize +
            spacing +
            painter.width +
            spacing +
            iconSize +
            (horizontalPadding * 2) +
            (borderWidth * 2) +
            4;

        final showText = constraints.maxWidth >= requiredWidth;

        if (showText) {
          return _CardActionsFull(
            currentSize: currentSize,
            maxSize: maxSize,
            groupId: groupId,
            inGroup: inGroup,
          );
        } else {
          return _CardActionsIcon(groupId: groupId, inGroup: inGroup);
        }
      },
    );
  }
}

class _CardActionsFull extends StatelessWidget {
  final int currentSize;
  final int maxSize;
  final int groupId;
  final bool inGroup;
  VoidCallback? onLeave;

  _CardActionsFull({
    required this.currentSize,
    required this.maxSize,
    required this.groupId,
    required this.inGroup,
    this.onLeave,
  });

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    return FittedBox(
      fit: BoxFit.scaleDown,
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          borderRadius: BorderRadius.circular(12),
          onTapDown: (details) => GroupContextMenu.show(
            context,
            details.globalPosition,
            groupId,
            inGroup,
            onLeave,
          ),
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 6.5, vertical: 2.5),
            decoration: BoxDecoration(
              color: colorScheme.inversePrimary,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(
                color: colorScheme.primary.withAlpha(60),
                width: 1.5,
              ),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(
                  Icons.group,
                  size: 14,
                  color: colorScheme.onPrimaryContainer,
                ),
                const SizedBox(width: 4),
                Text(
                  "$currentSize/$maxSize",
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                    color: colorScheme.onPrimaryContainer,
                  ),
                ),
                const SizedBox(width: 4),
                Icon(
                  Icons.more_vert,
                  size: 14,
                  color: colorScheme.onPrimaryContainer,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _CardActionsIcon extends StatelessWidget {
  final int groupId;
  final bool inGroup;
  VoidCallback? onLeave;
  _CardActionsIcon({
    required this.groupId,
    required this.inGroup,
    this.onLeave,
  });

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;

    return FittedBox(
      fit: BoxFit.scaleDown,
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          borderRadius: BorderRadius.circular(15),
          onTapDown: (details) => GroupContextMenu.show(
            context,
            details.globalPosition,
            groupId,
            inGroup,
            onLeave,
          ),
          child: Container(
            width: 30,
            height: 30,
            decoration: BoxDecoration(
              color: colorScheme.inversePrimary,
              shape: BoxShape.circle,
              border: Border.all(
                color: colorScheme.primary.withAlpha(60),
                width: 1.5,
              ),
            ),
            child: Icon(
              Icons.more_vert,
              size: 14,
              color: colorScheme.onPrimaryContainer,
            ),
          ),
        ),
      ),
    );
  }
}

class GroupContextMenu {
  static Future<void> show(
    BuildContext context,
    Offset position,
    int groupId,
    bool inGroup,
    Function? onLeave,
  ) async {
    final overlay = Overlay.of(context).context.findRenderObject() as RenderBox;

    await showMenu<String>(
      context: context,
      position: RelativeRect.fromRect(
        Rect.fromPoints(position, position),
        Offset.zero & overlay.size,
      ),
      items: [
        if (inGroup)
          PopupMenuItem(
            value: 'view',
            onTap: () => context.push("/group/$groupId"),
            child: const ListTile(
              leading: Icon(Icons.visibility),
              title: Text('View group'),
              dense: true,
            ),
          ),

        if (!inGroup)
          PopupMenuItem(
            value: 'join',
            onTap: () {},
            child: const ListTile(
              leading: Icon(Icons.add_circle_outline),
              title: Text('Join Group'),
              dense: true,
            ),
          ),
        PopupMenuItem(
          value: 'chat',
          onTap: () => context.push("/group/$groupId/chat"),
          child: const ListTile(
            leading: Icon(Icons.message),
            title: Text('Open Chat'),
            dense: true,
          ),
        ),
        PopupMenuItem(
          value: 'members',
          onTap: () => context.push("/group/$groupId/members"),
          child: const ListTile(
            leading: Icon(Icons.people),
            title: Text('View members'),
            dense: true,
          ),
        ),
        const PopupMenuDivider(),
        PopupMenuItem(
          value: 'leave',
          onTap: () async {
            final ok = await GroupDatabase.leaveGroup(groupId);
            if (ok) {
              if (onLeave != null) {
                onLeave();
              }
            }
          },
          child: const ListTile(
            leading: Icon(Icons.exit_to_app, color: Colors.red),
            title: Text('Leave group', style: TextStyle(color: Colors.red)),
            dense: true,
          ),
        ),
      ],
    );
  }
}

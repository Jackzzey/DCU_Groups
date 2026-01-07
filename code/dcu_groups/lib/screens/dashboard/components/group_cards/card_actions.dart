import 'package:flutter/material.dart';

class CardActions extends StatelessWidget {
  final int currentSize;
  final int maxSize;
  const CardActions({super.key, this.currentSize = 1, this.maxSize = 50});

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        const iconSize = 14.0;
        const spacing = 4.0;
        const horizontalPadding = 8.0;
        const borderWidth = 1.5;
        final textStyle = TextStyle(fontSize: 12, fontWeight: FontWeight.w600);

        final painter = TextPainter(
          text: TextSpan(text: "$currentSize/$maxSize", style: textStyle),
          maxLines: 1,
          textDirection: TextDirection.ltr,
        )..layout();

        // Calculate required width more tightly - add some buffer for safety
        final requiredWidth =
            iconSize + spacing + painter.width + spacing + iconSize + 
            (horizontalPadding * 2) + (borderWidth * 2) + 4; // small buffer
        final showText = constraints.maxWidth >= requiredWidth;

        if (showText) {
          return _CardActionsFull(
            currentSize: currentSize,
            maxSize: maxSize,
          );
        } else {
          return _CardActionsIcon();
        }
      },
    );
  }
}

class _CardActionsFull extends StatelessWidget {
  final int currentSize;
  final int maxSize;

  const _CardActionsFull({
    required this.currentSize,
    required this.maxSize,
  });

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    const iconSize = 14.0;
    const spacing = 4.0;
    const horizontalPadding = 8.0;
    const verticalPadding = 4.0;
    const borderWidth = 1.5;
    final textStyle = TextStyle(fontSize: 12, fontWeight: FontWeight.w600);

    return FittedBox(
      fit: BoxFit.scaleDown,
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          borderRadius: BorderRadius.circular(12),
          onTapDown: (details) =>
              GroupContextMenu.show(context, details.globalPosition),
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
                Icon(
                  Icons.group,
                  size: iconSize,
                  color: colorScheme.onPrimaryContainer,
                ),
                const SizedBox(width: spacing),
                Text(
                  "$currentSize/$maxSize",
                  style: textStyle.copyWith(
                    color: colorScheme.onPrimaryContainer,
                  ),
                ),
                const SizedBox(width: spacing),
                Icon(
                  Icons.more_vert,
                  size: iconSize,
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
  const _CardActionsIcon();

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    const iconSize = 14.0;
    const horizontalPadding = 8.0;
    const borderWidth = 1.5;
    const naturalHeight = iconSize + (horizontalPadding * 2);

    return FittedBox(
      fit: BoxFit.scaleDown,
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          borderRadius: BorderRadius.circular(naturalHeight / 2),
          onTapDown: (details) =>
              GroupContextMenu.show(context, details.globalPosition),
          child: SizedBox(
            width: naturalHeight,
            height: naturalHeight,
            child: Container(
              padding: const EdgeInsets.all(
                horizontalPadding - borderWidth,
              ),
              decoration: BoxDecoration(
                color: colorScheme.inversePrimary,
                shape: BoxShape.circle,
                border: Border.all(
                  color: colorScheme.primary.withAlpha(60),
                  width: borderWidth,
                ),
              ),
              child: Icon(
                Icons.more_vert,
                size: iconSize,
                color: colorScheme.onPrimaryContainer,
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class GroupContextMenu {
  static Future<void> show(BuildContext context, Offset position) async {
    final overlay =
        Overlay.of(context).context.findRenderObject() as RenderBox;
    await showMenu<String>(
      context: context,
      position: RelativeRect.fromRect(
        Rect.fromPoints(position, position),
        Offset.zero & overlay.size,
      ),
      items: const [
        PopupMenuItem(
          value: 'view',
          child: ListTile(
            contentPadding: EdgeInsets.symmetric(horizontal: 16),
            leading: Icon(Icons.visibility),
            title: Text('View group'),
            dense: true,
          ),
        ),
        PopupMenuItem(
          value: 'chat',
          child: ListTile(
            contentPadding: EdgeInsets.symmetric(horizontal: 16),
            leading: Icon(Icons.message),
            title: Text('Open Chat'),
            dense: true,
          ),
        ),
        PopupMenuItem(
          value: 'members',
          child: ListTile(
            contentPadding: EdgeInsets.symmetric(horizontal: 16),
            leading: Icon(Icons.people),
            title: Text('View members'),
            dense: true,
          ),
        ),
        PopupMenuItem(
          value: 'leave',
          child: ListTile(
            contentPadding: EdgeInsets.symmetric(horizontal: 16),
            leading: Icon(Icons.exit_to_app),
            title: Text('Leave group'),
            dense: true,
          ),
        ),
        PopupMenuDivider(),
        PopupMenuItem(
          value: 'report',
          child: ListTile(
            contentPadding: EdgeInsets.symmetric(horizontal: 16),
            leading: Icon(Icons.flag),
            title: Text('Report group'),
            dense: true,
          ),
        ),
      ],
    );
  }
}
import 'package:dcu_groups/components/async_image.dart';
import 'package:dcu_groups/services/db/models/models.dart';
import 'package:dcu_groups/components/group_cards/card_actions.dart';
import 'package:dcu_groups/components/group_cards/group_card.dart';
import 'package:dcu_groups/components/group_cards/group_role_badge.dart';
import 'package:flutter/material.dart';

class GroupCardPortrait extends StatefulWidget with GroupCard {
  @override
  final Group group;
  const GroupCardPortrait({super.key, required this.group});

  @override
  State<GroupCardPortrait> createState() => _GroupCardPortraitState();
}

class _GroupCardPortraitState extends State<GroupCardPortrait> {
  bool _hovering = false;
  late Future<GroupRole?> _roleFuture;

  @override
  void initState() {
    super.initState();
    _roleFuture = widget.getGroupRole();
  }

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(8),
        child: AspectRatio(
          aspectRatio: 2 / 3,
          child: _GroupCardContainer(
            hovering: _hovering,
            onTap: () => widget.onCardClick(context),
            onHoverChanged: (value) => setState(() => _hovering = value),
            child: FutureBuilder<GroupRole?>(
              future: _roleFuture,
              builder: (context, snapshot) {
                return GroupCardPortraitContent(
                  group: widget.group,
                  role: snapshot.data,
                );
              },
            ),
          ),
        ),
      ),
    );
  }
}

class _GroupCardContainer extends StatelessWidget {
  final bool hovering;
  final VoidCallback onTap;
  final ValueChanged<bool> onHoverChanged;
  final Widget child;

  const _GroupCardContainer({
    required this.hovering,
    required this.onTap,
    required this.onHoverChanged,
    required this.child,
  });

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;

    return Material(
      color: Colors.transparent,
      child: InkWell(
        borderRadius: BorderRadius.circular(12),
        onTap: onTap,
        onHover: onHoverChanged,
        hoverColor: Colors.transparent,
        child: AnimatedScale(
          scale: hovering ? 1.01 : 1.0,
          duration: const Duration(milliseconds: 200),
          curve: Curves.easeInOut,
          child: Container(
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: colorScheme.outlineVariant, width: 1),
            ),
            child: Card(
              elevation: hovering ? 8 : 4,
              margin: EdgeInsets.zero,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12),
              ),
              clipBehavior: Clip.antiAlias,
              child: child,
            ),
          ),
        ),
      ),
    );
  }
}

class GroupCardPortraitContent extends StatelessWidget {
  final Group group;
  final GroupRole? role;

  const GroupCardPortraitContent({
    super.key,
    required this.group,
    required this.role,
  });

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;

    return Stack(
      children: [
        Positioned.fill(
          child: AsyncImage(
            url: "https://picsum.photos/seed/${group.id}/200/300",
          ),
        ),
        Positioned(
          top: 4,
          left: 4,
          right: 4,
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            mainAxisSize: MainAxisSize.min,
            children: [
              if (role != null) Flexible(child: GroupRoleBadge(role: role!)),
              CardActions(
                groupId: group.id!,
                inGroup: role != null,
                currentSize: group.members.length,
                maxSize: group.memberLimit,
              ),
            ],
          ),
        ),
        Positioned(
          left: 0,
          right: 0,
          bottom: 0,
          child: Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: [
                  Colors.transparent,
                  colorScheme.surface.withAlpha(200),
                  colorScheme.surface,
                ],
              ),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  group.name,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                Text(
                  "${group.members.length} Members",
                  style: TextStyle(
                    fontSize: 12,
                    color: colorScheme.onSurfaceVariant,
                  ),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }
}

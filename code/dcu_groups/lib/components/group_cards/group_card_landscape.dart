import 'package:dcu_groups/components/async_image.dart';
import 'package:dcu_groups/services/db/models/models.dart';
import 'package:dcu_groups/components/group_cards/card_actions.dart';
import 'package:dcu_groups/components/group_cards/group_card.dart';
import 'package:dcu_groups/components/group_cards/group_role_badge.dart';
import 'package:flutter/material.dart';

class GroupCardLandscape extends StatefulWidget with GroupCard {
  @override
  final Group group;

  const GroupCardLandscape({super.key, required this.group});

  @override
  State<GroupCardLandscape> createState() => _GroupCardLandscapeState();
}

class _GroupCardLandscapeState extends State<GroupCardLandscape> {
  bool _hovering = false;
  late Future<GroupRole> _roleFuture;

  @override
  void initState() {
    super.initState();
    _roleFuture = widget.getGroupRole();
  }

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
        child: AspectRatio(
          aspectRatio: 3 / 2,
          child: _GroupCardContainer(
            hovering: _hovering,
            onTap: () => widget.onCardClick(context),
            onHoverChanged: (value) => setState(() => _hovering = value),
            child: Column(
              children: [
                Expanded(
                  flex: 7,
                  child: FutureBuilder<GroupRole>(
                    future: _roleFuture,
                    initialData: GroupRole.member,
                    builder: (context, snapshot) {
                      return GroupCardImageHeader(
                        groupId: widget.group.id!,
                        role: snapshot.data ?? GroupRole.member,
                      );
                    },
                  ),
                ),
                Expanded(flex: 3, child: GroupCardFooter(group: widget.group)),
              ],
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
              border: Border.all(color: colorScheme.primary, width: 1),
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

class GroupCardImageHeader extends StatelessWidget {
  final int groupId;
  final GroupRole? role;

  const GroupCardImageHeader({
    super.key,
    required this.groupId,
    required this.role,
  });

  @override
  Widget build(BuildContext context) {
    debugPrint("role: $role");
    return Stack(
      children: [
        Positioned.fill(
          child: AsyncImage(
            url: "https://picsum.photos/500/200?group=$groupId",
          ),
        ),
        if (role != null)
          Positioned(top: 8, left: 8, child: GroupRoleBadge(role: role!)),
        Positioned(
          top: 8,
          right: 8,
          child: CardActions(groupId: groupId, inGroup: role != null),
        ),
      ],
    );
  }
}

class GroupCardFooter extends StatelessWidget {
  final Group group;
  const GroupCardFooter({super.key, required this.group});

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final padding = constraints.maxWidth * 0.05;
        final colorScheme = Theme.of(context).colorScheme;
        const iconSize = 30.0;
        final maxRowWidth = constraints.maxWidth - padding * 2;

        return Container(
          decoration: BoxDecoration(
            color: Colors.white.withAlpha(10),
            border: BorderDirectional(
              top: BorderSide(color: colorScheme.primary, width: 1),
            ),
          ),
          child: Stack(
            children: [
              Container(
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.bottomLeft,
                    end: Alignment.topRight,
                    colors: [
                      colorScheme.inversePrimary.withAlpha(100),
                      colorScheme.inversePrimary.withAlpha(200),
                    ],
                  ),
                ),
              ),
              Padding(
                padding: EdgeInsets.symmetric(
                  horizontal: padding,
                  vertical: 12,
                ),
                child: ConstrainedBox(
                  constraints: BoxConstraints(maxWidth: maxRowWidth),
                  child: FittedBox(
                    fit: BoxFit.scaleDown,
                    alignment: Alignment.centerLeft,
                    child: SizedBox(
                      width: maxRowWidth,
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        crossAxisAlignment: CrossAxisAlignment.center,
                        children: [
                          Column(
                            mainAxisSize: MainAxisSize.min,
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                group.name,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: TextStyle(
                                  fontSize: 16,
                                  fontWeight: FontWeight.w700,
                                  color: colorScheme.onSurface.withAlpha(240),
                                  shadows: [
                                    Shadow(
                                      color: Colors.black.withAlpha(30),
                                      blurRadius: 2,
                                      offset: const Offset(0, 1),
                                    ),
                                  ],
                                ),
                              ),
                              const SizedBox(height: 4),
                              Text(
                                "${group.members.length} Members",
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: TextStyle(
                                  fontSize: 13,
                                  color: colorScheme.onSurface.withAlpha(180),
                                ),
                              ),
                            ],
                          ),
                          Container(
                            width: iconSize,
                            height: iconSize,
                            decoration: BoxDecoration(
                              shape: BoxShape.circle,
                              gradient: LinearGradient(
                                begin: Alignment.topLeft,
                                end: Alignment.bottomRight,
                                colors: [
                                  Colors.white.withAlpha(40),
                                  Colors.white.withAlpha(10),
                                ],
                              ),
                              border: Border.all(
                                color: Colors.white.withAlpha(80),
                                width: 1,
                              ),
                              boxShadow: [
                                BoxShadow(
                                  color: Colors.black.withAlpha(20),
                                  blurRadius: 4,
                                  offset: const Offset(0, 2),
                                ),
                              ],
                            ),
                            child: Icon(
                              Icons.arrow_forward_ios_rounded,
                              size: 14,
                              color: colorScheme.onSurface.withAlpha(220),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}

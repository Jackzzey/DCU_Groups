import 'package:dcu_groups/components/async_image.dart';
import 'package:dcu_groups/models/group.dart';
import 'package:dcu_groups/screens/dashboard/components/group_cards/card_actions.dart';
import 'package:dcu_groups/screens/dashboard/components/group_cards/group_card.dart';
import 'package:dcu_groups/screens/dashboard/components/group_cards/group_role_badge.dart';
import 'package:flutter/material.dart';

class GroupCardLandscape extends StatefulWidget with GroupCard {
  @override
  final String groupId;
  @override
  final GroupRole? role;

  const GroupCardLandscape({super.key, required this.groupId, this.role});

  @override
  State<GroupCardLandscape> createState() => _GroupCardLandscapeState();
}

class _GroupCardLandscapeState extends State<GroupCardLandscape> {
  bool _hovering = false;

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
                Flexible(
                  flex: 7,
                  child: GroupCardImageHeader(
                    groupId: widget.groupId,
                    role: widget.role,
                  ),
                ),
                const Flexible(flex: 3, child: GroupCardFooter()),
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

class GroupCardImageHeader extends StatelessWidget {
  final String groupId;
  final GroupRole? role;

  const GroupCardImageHeader({
    super.key,
    required this.groupId,
    required this.role,
  });

  @override
  Widget build(BuildContext context) {
    return Stack(
      children: [
        Positioned.fill(
          child: AsyncImage(
            url: "https://picsum.photos/200/300?group=$groupId",
          ),
        ),
        if (role != null)
          Positioned(top: 8, left: 8, child: GroupRoleBadge(role: role!)),
        const Positioned(top: 8, right: 8, child: CardActions()),
      ],
    );
  }
}

class GroupCardFooter extends StatelessWidget {
  const GroupCardFooter({super.key});

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final padding = constraints.maxWidth * .05;

        return Padding(
          padding: EdgeInsets.symmetric(horizontal: padding),
          child: Align(
            alignment: Alignment.centerLeft,
            child: FittedBox(
              fit: BoxFit.scaleDown,
              alignment: Alignment.centerLeft,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: const [
                  Text(
                    "Title",
                    style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
                  ),
                  Text(
                    "Subtitle",
                    style: TextStyle(fontSize: 14, color: Colors.grey),
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }
}

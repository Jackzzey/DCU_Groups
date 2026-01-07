import 'package:dcu_groups/components/async_image.dart';
import 'package:dcu_groups/models/group.dart';
import 'package:dcu_groups/screens/dashboard/components/group_cards/card_actions.dart';
import 'package:dcu_groups/screens/dashboard/components/group_cards/group_card.dart';
import 'package:dcu_groups/screens/dashboard/components/group_cards/group_role_badge.dart';
import 'package:flutter/material.dart';

class GroupCardListItem extends StatefulWidget with GroupCard {
  @override
  final String groupId;
  @override
  final GroupRole? role;
  const GroupCardListItem({super.key, required this.groupId, this.role});

  @override
  State<GroupCardListItem> createState() => _GroupCardListItemState();
}

class _GroupCardListItemState extends State<GroupCardListItem> {
  bool _hovering = false;

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;

    return Center(
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
        child: LayoutBuilder(
          builder: (context, constraints) {
            return ConstrainedBox(
              constraints: BoxConstraints(
                maxWidth: constraints.maxWidth,
                maxHeight: constraints.maxHeight,
              ),
              child: AspectRatio(
                aspectRatio: 5 / 1,
                child: Material(
                  color: Colors.transparent,
                  child: InkWell(
                    borderRadius: BorderRadius.circular(12),
                    onTap: () => widget.onCardClick(context),
                    onHover: (hovering) => setState(() => _hovering = hovering),
                    hoverColor: Colors.transparent,
                    child: AnimatedScale(
                      scale: _hovering ? 1.01 : 1.0,
                      duration: const Duration(milliseconds: 200),
                      curve: Curves.easeInOut,
                      child: Container(
                        decoration: BoxDecoration(
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(
                            color: colorScheme.outlineVariant,
                            width: 1,
                          ),
                        ),
                        child: Card(
                          elevation: _hovering ? 8 : 4,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(12),
                          ),

                          clipBehavior: Clip.antiAlias,
                          margin: EdgeInsets.zero,
                          child: LayoutBuilder(
                            builder: (context, cardConstraints) {
                              return Container(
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
                                child: Row(
                                  children: [
                                    SizedBox(
                                      width: cardConstraints.maxHeight,
                                      height: cardConstraints.maxHeight,
                                      child: Padding(
                                        padding: EdgeInsets.all(
                                          cardConstraints.maxHeight * 0.08,
                                        ),
                                        child: ClipRRect(
                                          borderRadius: BorderRadius.circular(
                                            8,
                                          ),
                                          child: AsyncImage(
                                            url:
                                                "https://picsum.photos/200/300?group=${widget.groupId}",
                                          ),
                                        ),
                                      ),
                                    ),
                                    Expanded(
                                      child: Padding(
                                        padding: EdgeInsets.symmetric(
                                          vertical:
                                              cardConstraints.maxHeight * 0.1,
                                          horizontal:
                                              cardConstraints.maxHeight * 0.15,
                                        ),
                                        child: FittedBox(
                                          fit: BoxFit.scaleDown,
                                          alignment: Alignment.centerLeft,
                                          child: Column(
                                            crossAxisAlignment:
                                                CrossAxisAlignment.start,
                                            mainAxisSize: MainAxisSize.min,
                                            children: [
                                              Text(
                                                "Title",
                                                style: TextStyle(
                                                  fontSize: 16,
                                                  fontWeight: FontWeight.bold,
                                                ),
                                              ),
                                              SizedBox(height: 4),
                                              Text(
                                                "Subtitle",
                                                style: TextStyle(
                                                  fontSize: 14,
                                                  color: Colors.grey,
                                                ),
                                              ),
                                            ],
                                          ),
                                        ),
                                      ),
                                    ),
                                    SizedBox(
                                      width: cardConstraints.maxHeight * 4 / 3,
                                      child: Padding(
                                        padding: EdgeInsets.all(
                                          cardConstraints.maxHeight * 0.1,
                                        ),
                                        child: Column(
                                          mainAxisAlignment:
                                              MainAxisAlignment.center,
                                          crossAxisAlignment:
                                              CrossAxisAlignment.end,
                                          mainAxisSize: MainAxisSize.min,
                                          children: [
                                            if (widget.role != null)
                                              Flexible(
                                                child: FittedBox(
                                                  fit: BoxFit.scaleDown,
                                                  child: GroupRoleBadge(
                                                    role: widget.role!,
                                                  ),
                                                ),
                                              ),
                                            if (widget.role != null)
                                              SizedBox(
                                                height:
                                                    cardConstraints.maxHeight *
                                                    0.05,
                                              ),
                                            Flexible(
                                              child: CardActions(
                                                currentSize: 12,
                                                maxSize: 50,
                                              ),
                                            ),
                                          ],
                                        ),
                                      ),
                                    ),
                                    Padding(
                                      padding: EdgeInsetsGeometry.all(12),
                                      child: Container(
                                        width: cardConstraints.maxHeight / 2,
                                        height: cardConstraints.maxHeight / 2,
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
                                        child: FittedBox(
                                          fit: BoxFit.scaleDown,
                                          child: Icon(
                                            Icons.arrow_forward_ios_rounded,
                                            size: 14,
                                            color: colorScheme.onSurface
                                                .withAlpha(220),
                                          ),
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                              );
                            },
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            );
          },
        ),
      ),
    );
  }
}

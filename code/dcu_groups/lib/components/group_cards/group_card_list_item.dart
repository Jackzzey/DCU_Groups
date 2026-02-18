import 'package:dcu_groups/components/async_image.dart';
import 'package:dcu_groups/services/db/models/models.dart';
import 'package:dcu_groups/components/group_cards/card_actions.dart';
import 'package:dcu_groups/components/group_cards/group_card.dart';
import 'package:dcu_groups/components/group_cards/group_role_badge.dart';
import 'package:flutter/material.dart';

<<<<<<< HEAD
=======
String _unescapeHtml(String text) {
  return text
      .replaceAll('&amp;', '&')
      .replaceAll('&lt;', '<')
      .replaceAll('&gt;', '>')
      .replaceAll('&quot;', '"')
      .replaceAll('&#39;', "'")
      .replaceAll('&apos;', "'")
      .replaceAll('&nbsp;', ' ');
}

>>>>>>> e32441277066619e15fd160499c3c8f389b56f3e
class GroupCardListItem extends StatefulWidget with GroupCard {
  @override
  final Group group;
  @override
  final void Function(BuildContext, Group)? onTapOverride;
  const GroupCardListItem({super.key, required this.group, this.onTapOverride});

  @override
  State<GroupCardListItem> createState() => _GroupCardListItemState();
}

class _GroupCardListItemState extends State<GroupCardListItem> {
  bool _hovering = false;
  late Future<GroupRole?> _roleFuture;

  @override
  void initState() {
    super.initState();
    _roleFuture = widget.getGroupRole();
  }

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
                                                "https://picsum.photos/200/300?group=${widget.group.id}",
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
<<<<<<< HEAD
                                                widget.group.name,
=======
                                                _unescapeHtml(widget.group.name),
>>>>>>> e32441277066619e15fd160499c3c8f389b56f3e
                                                style: const TextStyle(
                                                  fontSize: 16,
                                                  fontWeight: FontWeight.bold,
                                                ),
                                              ),
                                              const SizedBox(height: 4),
                                              Text(
                                                "${widget.group.members.length} Members",
                                                style: const TextStyle(
                                                  fontSize: 14,
                                                  color: Colors.grey,
                                                ),
                                              ),
                                              if (widget
                                                  .group
                                                  .categories
                                                  .isNotEmpty) ...[
                                                const SizedBox(height: 6),
                                                Wrap(
                                                  spacing: 4,
                                                  runSpacing: 4,
                                                  children: widget.group.categories.take(2).map((
                                                    category,
                                                  ) {
                                                    return Container(
                                                      padding:
                                                          const EdgeInsets.symmetric(
                                                            horizontal: 6,
                                                            vertical: 2,
                                                          ),
                                                      decoration: BoxDecoration(
                                                        color: colorScheme
                                                            .primaryContainer,
                                                        borderRadius:
                                                            BorderRadius.circular(
                                                              4,
                                                            ),
                                                      ),
                                                      child: Text(
                                                        category.name,
                                                        style: TextStyle(
                                                          fontSize: 10,
                                                          color: colorScheme
                                                              .onPrimaryContainer,
                                                          fontWeight:
                                                              FontWeight.w500,
                                                        ),
                                                      ),
                                                    );
                                                  }).toList(),
                                                ),
                                              ],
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
                                        child: FutureBuilder<GroupRole?>(
                                          future: _roleFuture,
                                          builder: (context, snapshot) {
                                            final role = snapshot.data;
                                            return Column(
                                              mainAxisAlignment:
                                                  MainAxisAlignment.center,
                                              crossAxisAlignment:
                                                  CrossAxisAlignment.end,
                                              mainAxisSize: MainAxisSize.min,
                                              children: [
                                                if (role != null)
                                                  Flexible(
                                                    child: FittedBox(
                                                      fit: BoxFit.scaleDown,
                                                      child: GroupRoleBadge(
                                                        role: role,
                                                      ),
                                                    ),
                                                  ),
                                                if (role != null)
                                                  SizedBox(
                                                    height:
                                                        cardConstraints
                                                            .maxHeight *
                                                        0.05,
                                                  ),
                                                Flexible(
                                                  child: CardActions(
                                                    currentSize: widget
                                                        .group
                                                        .members
                                                        .length,
                                                    maxSize: widget
                                                        .group
                                                        .memberLimit,
                                                    groupId: widget.group.id!,
                                                    inGroup: role != null,
                                                  ),
                                                ),
                                              ],
                                            );
                                          },
                                        ),
                                      ),
                                    ),
                                    FutureBuilder<GroupRole?>(
                                      future: _roleFuture,
                                      builder: (context, snapshot) {
                                        final role = snapshot.data;
                                        if (role != null) {
                                          return Padding(
                                            padding: const EdgeInsets.all(12),
                                            child: Container(
                                              width:
                                                  cardConstraints.maxHeight / 2,
                                              height:
                                                  cardConstraints.maxHeight / 2,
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
                                                  color: Colors.white.withAlpha(
                                                    80,
                                                  ),
                                                  width: 1,
                                                ),
                                                boxShadow: [
                                                  BoxShadow(
                                                    color: Colors.black
                                                        .withAlpha(20),
                                                    blurRadius: 4,
                                                    offset: const Offset(0, 2),
                                                  ),
                                                ],
                                              ),
                                              child: Center(
                                                child: Icon(
                                                  Icons
                                                      .arrow_forward_ios_rounded,
                                                  size: 14,
                                                  color: colorScheme.onSurface
                                                      .withAlpha(220),
                                                ),
                                              ),
                                            ),
                                          );
                                        }
                                        return SizedBox.shrink();
                                      },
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

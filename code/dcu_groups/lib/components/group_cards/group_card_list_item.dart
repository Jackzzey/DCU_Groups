import 'package:dcu_groups/components/async_image.dart';
import 'package:dcu_groups/services/db/models/models.dart';
import 'package:dcu_groups/components/group_cards/card_actions.dart';
import 'package:dcu_groups/components/group_cards/group_card.dart';
import 'package:dcu_groups/components/group_cards/group_role_badge.dart';
import 'package:flutter/material.dart';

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
                    onHover: (hovering) =>
                        setState(() => _hovering = hovering),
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
                                color: colorScheme.surfaceContainerLow,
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
                                          borderRadius:
                                              BorderRadius.circular(8),
                                          child: AsyncImage(
                                            url:
                                                "https://picsum.photos/seed/${widget.group.id}/200/200",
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
                                                _unescapeHtml(
                                                  widget.group.name,
                                                ),
                                                style: TextStyle(
                                                  fontSize: 16,
                                                  fontWeight: FontWeight.bold,
                                                  color: colorScheme.onSurface,
                                                ),
                                              ),
                                              const SizedBox(height: 4),
                                              Text(
                                                "${widget.group.members.length} Members",
                                                style: TextStyle(
                                                  fontSize: 14,
                                                  color: colorScheme
                                                      .onSurfaceVariant,
                                                ),
                                              ),
                                              if (widget.group.categories
                                                  .isNotEmpty) ...[
                                                const SizedBox(height: 6),
                                                Wrap(
                                                  spacing: 4,
                                                  runSpacing: 4,
                                                  children: widget.group
                                                      .categories
                                                      .take(2)
                                                      .map((category) {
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
                                    FutureBuilder<GroupRole?>(
                                      future: _roleFuture,
                                      builder: (context, snapshot) {
                                        final role = snapshot.data;
                                        return Row(
                                          mainAxisSize: MainAxisSize.min,
                                          children: [
                                            SizedBox(
                                              width:
                                                  cardConstraints.maxHeight *
                                                  4 /
                                                  3,
                                              child: Padding(
                                                padding: EdgeInsets.all(
                                                  cardConstraints.maxHeight *
                                                      0.1,
                                                ),
                                                child: Column(
                                                  mainAxisAlignment:
                                                      MainAxisAlignment.center,
                                                  crossAxisAlignment:
                                                      CrossAxisAlignment.end,
                                                  mainAxisSize:
                                                      MainAxisSize.min,
                                                  children: [
                                                    if (role != null) ...[
                                                      Flexible(
                                                        child: FittedBox(
                                                          fit: BoxFit.scaleDown,
                                                          child: GroupRoleBadge(
                                                            role: role,
                                                          ),
                                                        ),
                                                      ),
                                                      SizedBox(
                                                        height: cardConstraints
                                                                .maxHeight *
                                                            0.05,
                                                      ),
                                                    ],
                                                    Flexible(
                                                      child: CardActions(
                                                        currentSize: widget
                                                            .group
                                                            .members
                                                            .length,
                                                        maxSize: widget
                                                            .group
                                                            .memberLimit,
                                                        groupId:
                                                            widget.group.id!,
                                                        inGroup: role != null,
                                                      ),
                                                    ),
                                                  ],
                                                ),
                                              ),
                                            ),
                                            if (role != null)
                                              Padding(
                                                padding:
                                                    const EdgeInsets.symmetric(
                                                      horizontal: 8,
                                                    ),
                                                child: Icon(
                                                  Icons.chevron_right_rounded,
                                                  size: 20,
                                                  color: colorScheme.onSurface
                                                      .withValues(alpha: 0.6),
                                                ),
                                              ),
                                          ],
                                        );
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

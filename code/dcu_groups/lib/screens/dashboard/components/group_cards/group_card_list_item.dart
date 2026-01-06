import 'package:dcu_groups/components/async_image.dart';
import 'package:dcu_groups/screens/dashboard/components/group_cards/card_actions.dart';
import 'package:dcu_groups/screens/dashboard/components/group_cards/group_card.dart';
import 'package:flutter/material.dart';

class GroupCardListItem extends StatefulWidget with GroupCard {
  @override
  final String groupId;
  const GroupCardListItem({super.key, required this.groupId});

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
                aspectRatio: 4 / 1,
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
                          child: Row(
                            children: [
                              AspectRatio(
                                aspectRatio: 1,
                                child: AsyncImage(
                                  url:
                                      "https://picsum.photos/200/300?group=${widget.groupId}",
                                ),
                              ),
                              Expanded(
                                child: LayoutBuilder(
                                  builder: (context, constraints) {
                                    final spacerHeight =
                                        constraints.maxHeight * 0.05;

                                    return Padding(
                                      padding: EdgeInsets.symmetric(
                                        vertical: spacerHeight,
                                        horizontal: spacerHeight * 2,
                                      ),
                                      child: FittedBox(
                                        fit: BoxFit.scaleDown,
                                        alignment: Alignment.centerLeft,
                                        child: Column(
                                          crossAxisAlignment:
                                              CrossAxisAlignment.start,
                                          children: [
                                            Text(
                                              "Title",
                                              style: TextStyle(
                                                fontSize: 16,
                                                fontWeight: FontWeight.bold,
                                              ),
                                            ),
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
                                    );
                                  },
                                ),
                              ),
                              AspectRatio(
                                aspectRatio: 4 / 3,
                                child: Padding(
                                  padding: EdgeInsets.all(8),
                                  child: CardActions(),
                                ),
                              ),
                            ],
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

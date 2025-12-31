import 'package:dcu_groups/components/async_image.dart';
import 'package:dcu_groups/screens/dashboard/components/card_actions.dart';
import 'package:flutter/material.dart';

// need list view version
// need vertical cover style version

class GroupCard extends StatefulWidget {
  const GroupCard({super.key});

  @override
  State<GroupCard> createState() => _GroupCardState();
}

class _GroupCardState extends State<GroupCard> {
  bool _hovering = false;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: LayoutBuilder(
          builder: (context, constraints) {
            return ConstrainedBox(
              constraints: BoxConstraints(
                maxWidth: constraints.maxWidth,
                maxHeight: constraints.maxHeight,
              ),
              child: AspectRatio(
                aspectRatio: 3 / 2,
                child: Material(
                  color: Colors.transparent,
                  child: InkWell(
                    borderRadius: BorderRadius.circular(12),
                    onTap: () => debugPrint("Card tapped!"),
                    onHover: (hovering) => setState(() => _hovering = hovering),
                    hoverColor: Colors.transparent,
                    child: AnimatedScale(
                      scale: _hovering ? 1.01 : 1.0,
                      duration: const Duration(milliseconds: 200),
                      curve: Curves.easeInOut,
                      child: Card(
                        elevation: _hovering ? 8 : 4,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                        clipBehavior: Clip.antiAlias,
                        child: Column(
                          children: [
                            Flexible(
                              flex: 7,
                              child: Stack(
                                children: [
                                  Positioned.fill(
                                    child: AsyncImage(
                                      url: "https://picsum.photos/200/300",
                                    ),
                                  ),
                                  Positioned(
                                    top: 8,
                                    right: 8,
                                    child: CardActions(),
                                  ),
                                ],
                              ),
                            ),

                            Flexible(
                              flex: 3,
                              child: LayoutBuilder(
                                builder: (context, constraints) {
                                  final padding = constraints.maxWidth * .05;
                                  return Padding(
                                    padding: EdgeInsets.symmetric(
                                      horizontal: padding,
                                    ),
                                    child: Align(
                                      alignment: Alignment.centerLeft,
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
                                    ),
                                  );
                                },
                              ),
                            ),
                          ],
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

import 'package:dcu_groups/components/async_image.dart';
import 'package:dcu_groups/screens/dashboard/components/card_actions.dart';
import 'package:flutter/material.dart';

class GroupCardPortrait extends StatefulWidget {
  const GroupCardPortrait({super.key});

  @override
  State<GroupCardPortrait> createState() => _GroupCardPortraitState();
}

class _GroupCardPortraitState extends State<GroupCardPortrait> {
  bool _hovering = false;

  @override
  Widget build(BuildContext context) {
    final translucentColor = Theme.of(context).colorScheme.surface;
    return Center(
      child: Padding(
        padding: EdgeInsets.all(16),
        child: LayoutBuilder(
          builder: (context, constraints) {
            return ConstrainedBox(
              constraints: BoxConstraints(
                maxWidth: constraints.maxWidth,
                maxHeight: constraints.maxHeight,
              ),
              child: AspectRatio(
                aspectRatio: 2 / 3,
                child: Material(
                  color: Colors.transparent,
                  child: InkWell(
                    borderRadius: BorderRadius.circular(12),
                    onTap: () => debugPrint("Portrait tapped!"),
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
                        child: Stack(
                          children: [
                            Positioned.fill(
                              child: AsyncImage(
                                url: "https://picsum.photos/200/300",
                              ),
                            ),
                            Positioned(
                              left: 0,
                              right: 0,
                              bottom: 0,
                              child: Container(
                                decoration: BoxDecoration(
                                  gradient: LinearGradient(
                                    begin: Alignment.topCenter,
                                    end: Alignment.bottomCenter,
                                    colors: [
                                      Colors.transparent,
                                      translucentColor,
                                    ],
                                  ),
                                ),
                                padding: const EdgeInsets.all(16),
                                child: Text(
                                  "Title",
                                  style: TextStyle(
                                    fontSize: 16,
                                    fontWeight: FontWeight.bold,
                                  ),
                                ),
                              ),
                            ),

                            Positioned(top: 8, right: 8, child: CardActions()),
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

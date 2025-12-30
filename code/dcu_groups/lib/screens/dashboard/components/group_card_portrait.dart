import 'package:dcu_groups/screens/dashboard/components/top_right_actions.dart';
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
    final screenHeight = MediaQuery.of(context).size.height;
    final translucentColor = Theme.of(context).colorScheme.surface;
    return Center(
      child: Padding(
        padding: EdgeInsets.all(16),
        child: SizedBox(
          height: screenHeight * 0.4,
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
                          child: Image.network(
                            'https://picsum.photos/200/300',
                            fit: BoxFit.cover,
                            loadingBuilder: (context, child, progress) {
                              if (progress == null) return child;
                              return const Center(
                                child: Icon(
                                  Icons.image,
                                  size: 48,
                                  color: Colors.grey,
                                ),
                              );
                            },
                            errorBuilder: (context, _, __) {
                              return const Center(
                                child: Icon(
                                  Icons.broken_image,
                                  size: 48,
                                  color: Colors.red,
                                ),
                              );
                            },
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
                                colors: [Colors.transparent, translucentColor],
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
                        // need to abstract this
                        TopRightActions(),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

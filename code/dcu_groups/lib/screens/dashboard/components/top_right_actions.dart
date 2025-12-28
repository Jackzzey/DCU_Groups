import 'package:flutter/material.dart';

class TopRightActions extends StatefulWidget {
  const TopRightActions({super.key});

  @override
  State<TopRightActions> createState() => _TopRightActionsState();
}

class _TopRightActionsState extends State<TopRightActions> {
  @override
  Widget build(BuildContext context) {
    return Positioned(
      top: 8,
      right: 8,
      child: InkWell(
        borderRadius: BorderRadius.circular(8),
        onTap: () => debugPrint("Top-right tapped!"),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
          decoration: BoxDecoration(
            color: Colors.black45,
            borderRadius: BorderRadius.circular(8),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(Icons.person, color: Colors.white, size: 20),
              const SizedBox(width: 2),
              const Text(
                "1/50",
                style: TextStyle(color: Colors.white, fontSize: 12),
              ),
              const SizedBox(width: 4),
              Icon(Icons.more_vert, color: Colors.white, size: 20),
            ],
          ),
        ),
      ),
    );
  }
}

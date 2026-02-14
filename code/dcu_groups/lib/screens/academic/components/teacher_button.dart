import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

class TeacherButton extends StatefulWidget {
  const TeacherButton({super.key});

  @override
  State<TeacherButton> createState() => _TeacherButtonState();
}

class _TeacherButtonState extends State<TeacherButton> {
  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;

    return Hero(
      tag:"/academia/teacher-setup",
      child: Material(
        color: colorScheme.primary,
        borderRadius: BorderRadius.circular(12),
        child: InkWell(
          onTap: () {
            GoRouter.of(context).go("/academia/teacher-setup");
          },
          borderRadius: BorderRadius.circular(12),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(Icons.school, size: 32, color: colorScheme.onPrimary),
                const SizedBox(height: 8),
                FittedBox(
                  fit: BoxFit.scaleDown,
                  child: Text(
                    "Setup Groups",
                    style: theme.textTheme.labelMedium?.copyWith(
                      fontWeight: FontWeight.bold,
                      color: colorScheme.onPrimary,
                    ),
                    textAlign: TextAlign.center,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

import 'package:flutter/material.dart';

class LoadingScreen extends StatelessWidget {
  final ThemeData theme;
  final String? message;

  const LoadingScreen({super.key, required this.theme, this.message});

  @override
  Widget build(BuildContext context) {
    final colors = theme.colorScheme;

    return Container(
      color: colors.surface,
      alignment: Alignment.center,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          CircularProgressIndicator(
            valueColor: AlwaysStoppedAnimation(colors.primary),
            strokeWidth: 4,
          ),
          if (message != null) ...[
            const SizedBox(height: 16),
            Text(
              message!,
              style: theme.textTheme.bodyMedium?.copyWith(
                color: colors.onSurface,
              ),
            ),
          ],
        ],
      ),
    );
  }
}

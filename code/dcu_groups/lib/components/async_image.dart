import 'package:flutter/material.dart';

class AsyncImage extends StatelessWidget {
  final String url;
  const AsyncImage({super.key, required this.url});

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final iconSize = (constraints.biggest.shortestSide * 0.25).clamp(
          24.0,
          64.0,
        );

        return Stack(
          fit: StackFit.expand,
          children: [
            Center(
              child: Icon(Icons.image, size: iconSize, color: Colors.grey),
            ),
            Image.network(
              url,
              fit: BoxFit.cover,
              loadingBuilder: (context, child, progress) {
                if (progress == null) return child;
                return const SizedBox.shrink();
              },
              errorBuilder: (context, _, __) {
                return Center(
                  child: Icon(
                    Icons.broken_image,
                    size: iconSize,
                    color: Colors.red,
                  ),
                );
              },
            ),
          ],
        );
      },
    );
  }
}

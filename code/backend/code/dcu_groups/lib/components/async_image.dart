import 'package:flutter/material.dart';

class AsyncImage extends StatelessWidget {
  final String url;

  const AsyncImage({super.key, required this.url});

  @override
  Widget build(BuildContext context) {
    return Stack(
      fit: StackFit.expand,
      children: [
        const Center(child: Icon(Icons.image, size: 48, color: Colors.grey)),
        Image.network(
          url,
          fit: BoxFit.cover,
          loadingBuilder: (context, child, progress) {
            if (progress == null) return child;
            return const SizedBox.shrink();
          },
          errorBuilder: (context, _, __) {
            return const Center(
              child: Icon(Icons.broken_image, size: 48, color: Colors.red),
            );
          },
        ),
      ],
    );
  }
}

import 'package:flutter/material.dart';

// global page transition
final PageTransitionsTheme globalPageTransitions = const PageTransitionsTheme(
  builders: {
    TargetPlatform.android: _SlideFadePageTransitionsBuilder(),
    TargetPlatform.iOS: _SlideFadePageTransitionsBuilder(),
    TargetPlatform.linux: _SlideFadePageTransitionsBuilder(),
    TargetPlatform.macOS: _SlideFadePageTransitionsBuilder(),
    TargetPlatform.windows: _SlideFadePageTransitionsBuilder(),
  },
);

class _SlideFadePageTransitionsBuilder extends PageTransitionsBuilder {
  const _SlideFadePageTransitionsBuilder();

  @override
  Widget buildTransitions<T>(
    PageRoute<T> route,
    BuildContext context,
    Animation<double> animation,
    Animation<double> secondaryAnimation,
    Widget child,
  ) {
    final slideAnimation = Tween<Offset>(
      begin: const Offset(.05, 0),
      end: Offset.zero,
    ).animate(CurvedAnimation(parent: animation, curve: Curves.easeInOut));

    final fadeAnimation = CurvedAnimation(parent: animation, curve: Curves.easeInOut);

    return SlideTransition(
      position: slideAnimation,
      child: FadeTransition(opacity: fadeAnimation, child: child),
    );
  }
}

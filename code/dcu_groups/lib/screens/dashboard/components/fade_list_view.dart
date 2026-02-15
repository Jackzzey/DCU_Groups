import 'package:flutter/material.dart';

abstract class BaseFadeListViewState<T extends BaseFadeListView>
    extends State<T> {
  late ScrollController _controller;
  bool _showStartFade = false;
  bool _showEndFade = false;

  @override
  void initState() {
    super.initState();
    _controller = ScrollController();
    _controller.addListener(_updateFadeVisibility);
    WidgetsBinding.instance.addPostFrameCallback(
      (_) => _updateFadeVisibility(),
    );
  }

  void _updateFadeVisibility() {
    if (!_controller.hasClients) {
      setState(() {
        _showStartFade = false;
        _showEndFade = false;
      });
      return;
    }

    final position = _controller.position;
    setState(() {
      _showStartFade = position.pixels > 0;
      _showEndFade = position.pixels < position.maxScrollExtent;
    });
  }

  @override
  void didUpdateWidget(covariant T oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.children != widget.children ||
        oldWidget.scrollDirection != widget.scrollDirection) {
      WidgetsBinding.instance.addPostFrameCallback(
        (_) => _updateFadeVisibility(),
      );
    }
  }

  @override
  void dispose() {
    _controller.removeListener(_updateFadeVisibility);
    _controller.dispose();
    super.dispose();
  }

  Widget buildContent();
  Widget buildFade({required bool atStart});

  @override
  Widget build(BuildContext context) {
    return Stack(
      clipBehavior: Clip.none,
      children: [
        buildContent(),
        if (_showStartFade) buildFade(atStart: true),
        if (_showEndFade) buildFade(atStart: false),
      ],
    );
  }
}

abstract class BaseFadeListView extends StatefulWidget {
  final List<Widget> children;
  final Axis scrollDirection;
  final double fadeSize;
  final Color fadeColor;
  final EdgeInsets? padding;
  final ScrollPhysics? physics;

  const BaseFadeListView({
    super.key,
    required this.children,
    required this.scrollDirection,
    this.fadeSize = 30,
    this.fadeColor = const Color(0x88000000),
    this.padding,
    this.physics,
  });
}

class HorizontalFadeListView extends BaseFadeListView {
  final double height;
  final double? width;

  const HorizontalFadeListView({
    super.key,
    required super.children,
    required this.height,
    this.width,
    super.fadeSize = 30,
    super.fadeColor = const Color(0x88000000),
    super.padding,
    super.physics,
  }) : super(scrollDirection: Axis.horizontal);

  @override
  State<HorizontalFadeListView> createState() => _HorizontalFadeListViewState();
}

class _HorizontalFadeListViewState
    extends BaseFadeListViewState<HorizontalFadeListView> {
  @override
  Widget buildContent() {
    return SizedBox(
      width: widget.width,
      height: widget.height,
      child: Scrollbar(
        thumbVisibility: false, // show on hover (required for horizontal)
        controller: _controller,
        child: SingleChildScrollView(
          controller: _controller,
          scrollDirection: Axis.horizontal,
          physics: widget.physics,
          padding: widget.padding,
          child: Row(mainAxisSize: MainAxisSize.min, children: widget.children),
        ),
      ),
    );
  }

  @override
  Widget buildFade({required bool atStart}) {
    return IgnorePointer(
      child: Align(
        alignment: atStart ? Alignment.centerLeft : Alignment.centerRight,
        child: SizedBox(
          width: widget.fadeSize,
          height: widget.height,
          child: DecoratedBox(
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: atStart ? Alignment.centerLeft : Alignment.centerRight,
                end: atStart ? Alignment.centerRight : Alignment.centerLeft,
                colors: [widget.fadeColor, widget.fadeColor.withAlpha(0)],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class VerticalFadeListView extends BaseFadeListView {
  final double width;
  final double? height;

  const VerticalFadeListView({
    super.key,
    required super.children,
    required this.width,
    this.height,
    super.fadeSize = 30,
    super.fadeColor = const Color(0x88000000),
    super.padding,
    super.physics,
  }) : super(scrollDirection: Axis.vertical);

  @override
  State<VerticalFadeListView> createState() => _VerticalFadeListViewState();
}

class _VerticalFadeListViewState
    extends BaseFadeListViewState<VerticalFadeListView> {
  @override
  Widget buildContent() {
    return SizedBox(
      width: widget.width,
      height: widget.height,
      child: SingleChildScrollView(
        controller: _controller,
        scrollDirection: Axis.vertical,
        physics: widget.physics,
        padding: widget.padding,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: widget.children,
        ),
      ),
    );
  }

  @override
  Widget buildFade({required bool atStart}) {
    return Positioned(
      left: 0,
      right: 0,
      top: atStart ? 0 : null,
      bottom: atStart ? null : 0,
      child: IgnorePointer(
        child: Container(
          height: widget.fadeSize,
          decoration: BoxDecoration(
            gradient: LinearGradient(
              begin: atStart ? Alignment.topCenter : Alignment.bottomCenter,
              end: atStart ? Alignment.bottomCenter : Alignment.topCenter,
              colors: [widget.fadeColor, widget.fadeColor.withAlpha(0)],
            ),
          ),
        ),
      ),
    );
  }
}

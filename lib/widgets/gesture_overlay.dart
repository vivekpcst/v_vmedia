import 'package:flutter/material.dart';

class GestureOverlay extends StatelessWidget {
  final VoidCallback onTap;
  final void Function(TapDownDetails details) onDoubleTapDown;
  final void Function(DragUpdateDetails details, bool isLeft)
  onVerticalDragUpdate;
  final void Function(DragEndDetails details) onVerticalDragEnd;

  const GestureOverlay({
    super.key,
    required this.onTap,
    required this.onDoubleTapDown,
    required this.onVerticalDragUpdate,
    required this.onVerticalDragEnd,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        // Left half — brightness
        Expanded(
          child: GestureDetector(
            behavior: HitTestBehavior.opaque,
            onTap: onTap,
            onDoubleTapDown: onDoubleTapDown,
            onDoubleTap: () {}, // required to enable double-tap
            onVerticalDragUpdate: (d) => onVerticalDragUpdate(d, true),
            onVerticalDragEnd: onVerticalDragEnd,
          ),
        ),
        // Right half — volume + double-tap seek forward
        Expanded(
          child: GestureDetector(
            behavior: HitTestBehavior.opaque,
            onTap: onTap,
            onDoubleTapDown: onDoubleTapDown,
            onDoubleTap: () {},
            onVerticalDragUpdate: (d) => onVerticalDragUpdate(d, false),
            onVerticalDragEnd: onVerticalDragEnd,
          ),
        ),
      ],
    );
  }
}

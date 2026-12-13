import 'package:flutter/material.dart';

/// Clean, warm sunlit studio canvas (`#FFFBF7` fading softly into `#FAF6F2`
/// warm alabaster) with zero busy grids or distracting animations.
class StudioBackdrop extends StatelessWidget {
  const StudioBackdrop({super.key, required this.child});

  final Widget child;

  static const Color _topDaylight = Color(0xFFFFFBF7);
  static const Color _alabasterBase = Color(0xFFFAF6F2);

  @override
  Widget build(BuildContext context) {
    return Stack(
      fit: StackFit.expand,
      children: [
        const DecoratedBox(
          decoration: BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              stops: [0.0, 0.4, 1.0],
              colors: [_topDaylight, _alabasterBase, _alabasterBase],
            ),
          ),
        ),
        child,
      ],
    );
  }
}

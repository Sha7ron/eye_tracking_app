import 'package:flutter/material.dart';
import '../models/gaze_point.dart';

class GazeCursor extends StatelessWidget {
  final GazePoint? gazePoint;
  final Color color;
  final double size;

  const GazeCursor({
    Key? key,
    this.gazePoint,
    this.color = Colors.red,
    this.size = 30,
  }) : super(key: key);

  @override
  Widget build(BuildContext context) {
    if (gazePoint == null) return const SizedBox.shrink();

    return Positioned(
      left: gazePoint!.screenPosition.dx - size / 2,
      top: gazePoint!.screenPosition.dy - size / 2,
      child: IgnorePointer(
        child: Container(
          width: size,
          height: size,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            color: color.withOpacity(0.3),
            border: Border.all(
              color: color,
              width: 2,
            ),
          ),
          child: Center(
            child: Container(
              width: size / 3,
              height: size / 3,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: color,
              ),
            ),
          ),
        ),
      ),
    );
  }
}
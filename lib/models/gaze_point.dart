import 'dart:ui';

class GazePoint {
  final Offset screenPosition;
  final double confidence;
  final DateTime timestamp;

  GazePoint({
    required this.screenPosition,
    required this.confidence,
    DateTime? timestamp,
  }) : timestamp = timestamp ?? DateTime.now();

  @override
  String toString() {
    return 'GazePoint(x: ${screenPosition.dx.toStringAsFixed(1)}, y: ${screenPosition.dy.toStringAsFixed(1)}, confidence: ${confidence.toStringAsFixed(2)})';
  }
}
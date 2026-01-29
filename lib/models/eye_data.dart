import 'dart:ui';

class EyeData {
  final Offset? leftEyeCenter;
  final Offset? rightEyeCenter;
  final double leftEyeOpenness;
  final double rightEyeOpenness;
  final bool isBlinking;
  final DateTime timestamp;

  EyeData({
    this.leftEyeCenter,
    this.rightEyeCenter,
    this.leftEyeOpenness = 1.0,
    this.rightEyeOpenness = 1.0,
    this.isBlinking = false,
    DateTime? timestamp,
  }) : timestamp = timestamp ?? DateTime.now();

  Offset? get averageEyeCenter {
    if (leftEyeCenter != null && rightEyeCenter != null) {
      return Offset(
        (leftEyeCenter!.dx + rightEyeCenter!.dx) / 2,
        (leftEyeCenter!.dy + rightEyeCenter!.dy) / 2,
      );
    }
    return leftEyeCenter ?? rightEyeCenter;
  }

  double get averageOpenness => (leftEyeOpenness + rightEyeOpenness) / 2;

  bool get hasValidData => leftEyeCenter != null || rightEyeCenter != null;

  @override
  String toString() {
    return 'EyeData(openness: ${averageOpenness.toStringAsFixed(2)}, blinking: $isBlinking)';
  }
}
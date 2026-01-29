import 'package:flutter/material.dart';
import 'package:google_mlkit_face_detection/google_mlkit_face_detection.dart';
import '../models/eye_data.dart';

class FaceOverlay extends StatelessWidget {
  final Face? face;
  final EyeData? eyeData;
  final Size screenSize;

  const FaceOverlay({
    Key? key,
    this.face,
    this.eyeData,
    required this.screenSize,
  }) : super(key: key);

  @override
  Widget build(BuildContext context) {
    return CustomPaint(
      size: screenSize,
      painter: _FaceOverlayPainter(
        face: face,
        eyeData: eyeData,
      ),
    );
  }
}

class _FaceOverlayPainter extends CustomPainter {
  final Face? face;
  final EyeData? eyeData;

  _FaceOverlayPainter({
    this.face,
    this.eyeData,
  });

  @override
  void paint(Canvas canvas, Size size) {
    if (face == null || eyeData == null) return;

    final paint = Paint()
      ..color = Colors.green
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2.0;

    final eyePaint = Paint()
      ..color = Colors.blue
      ..style = PaintingStyle.fill;

    final blinkPaint = Paint()
      ..color = Colors.red
      ..style = PaintingStyle.fill;

    // Draw face bounding box
    final boundingBox = face!.boundingBox;
    canvas.drawRect(
      Rect.fromLTWH(
        boundingBox.left,
        boundingBox.top,
        boundingBox.width,
        boundingBox.height,
      ),
      paint,
    );

    // Draw left eye
    if (eyeData!.leftEyeCenter != null) {
      canvas.drawCircle(
        eyeData!.leftEyeCenter!,
        10,
        eyeData!.isBlinking ? blinkPaint : eyePaint,
      );
    }

    // Draw right eye
    if (eyeData!.rightEyeCenter != null) {
      canvas.drawCircle(
        eyeData!.rightEyeCenter!,
        10,
        eyeData!.isBlinking ? blinkPaint : eyePaint,
      );
    }

    // Draw eye openness text
    final textPainter = TextPainter(
      text: TextSpan(
        text: 'Eye Openness: ${(eyeData!.averageOpenness * 100).toStringAsFixed(0)}%',
        style: const TextStyle(
          color: Colors.white,
          fontSize: 16,
          backgroundColor: Colors.black54,
        ),
      ),
      textDirection: TextDirection.ltr,
    );
    textPainter.layout();
    textPainter.paint(canvas, const Offset(10, 10));
  }

  @override
  bool shouldRepaint(_FaceOverlayPainter oldDelegate) {
    return face != oldDelegate.face || eyeData != oldDelegate.eyeData;
  }
}
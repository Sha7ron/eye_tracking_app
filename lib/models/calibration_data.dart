import 'dart:convert';
import 'dart:ui';

class CalibrationData {
  final List<CalibrationPoint> points;
  final DateTime calibratedAt;
  final Offset offsetAdjustment;
  final double scaleFactor;

  CalibrationData({
    required this.points,
    DateTime? calibratedAt,
    this.offsetAdjustment = Offset.zero,
    this.scaleFactor = 1.0,
  }) : calibratedAt = calibratedAt ?? DateTime.now();

  bool get isValid => points.length >= 5;

  Map<String, dynamic> toJson() {
    return {
      'points': points.map((p) => p.toJson()).toList(),
      'calibratedAt': calibratedAt.toIso8601String(),
      'offsetX': offsetAdjustment.dx,
      'offsetY': offsetAdjustment.dy,
      'scaleFactor': scaleFactor,
    };
  }

  factory CalibrationData.fromJson(Map<String, dynamic> json) {
    return CalibrationData(
      points: (json['points'] as List)
          .map((p) => CalibrationPoint.fromJson(p))
          .toList(),
      calibratedAt: DateTime.parse(json['calibratedAt']),
      offsetAdjustment: Offset(json['offsetX'], json['offsetY']),
      scaleFactor: json['scaleFactor'],
    );
  }

  String toJsonString() => jsonEncode(toJson());

  factory CalibrationData.fromJsonString(String jsonString) {
    return CalibrationData.fromJson(jsonDecode(jsonString));
  }
}

class CalibrationPoint {
  final Offset targetPosition;
  final Offset gazePosition;
  final List<Offset> samples;

  CalibrationPoint({
    required this.targetPosition,
    required this.gazePosition,
    required this.samples,
  });

  Offset get offset => targetPosition - gazePosition;

  Map<String, dynamic> toJson() {
    return {
      'targetX': targetPosition.dx,
      'targetY': targetPosition.dy,
      'gazeX': gazePosition.dx,
      'gazeY': gazePosition.dy,
      'samples': samples.map((s) => {'x': s.dx, 'y': s.dy}).toList(),
    };
  }

  factory CalibrationPoint.fromJson(Map<String, dynamic> json) {
    return CalibrationPoint(
      targetPosition: Offset(json['targetX'], json['targetY']),
      gazePosition: Offset(json['gazeX'], json['gazeY']),
      samples: (json['samples'] as List)
          .map((s) => Offset(s['x'], s['y']))
          .toList(),
    );
  }
}
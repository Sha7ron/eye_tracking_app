import 'package:flutter/foundation.dart';
import 'dart:ui';
import '../models/eye_data.dart';
import '../models/gaze_point.dart';
import '../models/calibration_data.dart';

class GazeTrackerService extends ChangeNotifier {
  CalibrationData? _calibrationData;
  GazePoint? _currentGazePoint;
  final List<GazePoint> _gazeHistory = [];
  static const int _historySize = 5;

  CalibrationData? get calibrationData => _calibrationData;
  GazePoint? get currentGazePoint => _currentGazePoint;
  bool get isCalibrated => _calibrationData?.isValid ?? false;

  void setCalibrationData(CalibrationData data) {
    _calibrationData = data;
    notifyListeners();
  }

  void clearCalibration() {
    _calibrationData = null;
    notifyListeners();
  }

  GazePoint? calculateGazePoint(EyeData eyeData, Size screenSize) {
    if (!eyeData.hasValidData) return null;

    // Get eye center position
    final eyeCenter = eyeData.averageEyeCenter;
    if (eyeCenter == null) return null;

    // Basic gaze estimation (without calibration, this is just eye position)
    Offset gazePosition = eyeCenter;

    // Apply calibration if available
    if (_calibrationData != null && _calibrationData!.isValid) {
      gazePosition = _applyCalibratio(eyeCenter, screenSize);
    }

    // Create gaze point
    final gazePoint = GazePoint(
      screenPosition: gazePosition,
      confidence: eyeData.averageOpenness,
    );

    // Apply smoothing
    _gazeHistory.add(gazePoint);
    if (_gazeHistory.length > _historySize) {
      _gazeHistory.removeAt(0);
    }

    _currentGazePoint = _smoothGazePoint();
    notifyListeners();

    return _currentGazePoint;
  }

  Offset _applyCalibratio(Offset rawGaze, Size screenSize) {
    if (_calibrationData == null) return rawGaze;

    // Apply offset and scale adjustments
    Offset adjusted = Offset(
      rawGaze.dx + _calibrationData!.offsetAdjustment.dx,
      rawGaze.dy + _calibrationData!.offsetAdjustment.dy,
    );

    // Apply scale factor
    adjusted = Offset(
      adjusted.dx * _calibrationData!.scaleFactor,
      adjusted.dy * _calibrationData!.scaleFactor,
    );

    // Clamp to screen boundaries
    return Offset(
      adjusted.dx.clamp(0, screenSize.width),
      adjusted.dy.clamp(0, screenSize.height),
    );
  }

  GazePoint _smoothGazePoint() {
    if (_gazeHistory.isEmpty) {
      return GazePoint(
        screenPosition: Offset.zero,
        confidence: 0,
      );
    }

    // Simple moving average
    double sumX = 0;
    double sumY = 0;
    double sumConfidence = 0;

    for (final point in _gazeHistory) {
      sumX += point.screenPosition.dx;
      sumY += point.screenPosition.dy;
      sumConfidence += point.confidence;
    }

    final count = _gazeHistory.length;
    return GazePoint(
      screenPosition: Offset(sumX / count, sumY / count),
      confidence: sumConfidence / count,
    );
  }

  void reset() {
    _gazeHistory.clear();
    _currentGazePoint = null;
    notifyListeners();
  }
}
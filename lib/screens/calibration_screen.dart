import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../services/camera_service.dart';
import '../services/face_detector_service.dart';
import '../services/gaze_tracker_service.dart';
import '../services/calibration_service.dart';
import '../models/calibration_data.dart';
import '../models/eye_data.dart';
import 'dart:async';

class CalibrationScreen extends StatefulWidget {
  const CalibrationScreen({Key? key}) : super(key: key);

  @override
  State<CalibrationScreen> createState() => _CalibrationScreenState();
}

class _CalibrationScreenState extends State<CalibrationScreen> {
  final List<Offset> _calibrationTargets = [];
  final List<CalibrationPoint> _calibrationPoints = [];
  int _currentTargetIndex = 0;
  bool _isCollecting = false;
  final List<Offset> _currentSamples = [];
  Timer? _collectionTimer;

  @override
  void initState() {
    super.initState();
    _generateCalibrationTargets();
  }

  @override
  void dispose() {
    _collectionTimer?.cancel();
    super.dispose();
  }

  void _generateCalibrationTargets() {
    final size = MediaQuery.of(context).size;
    final padding = 100.0;

    // 9-point calibration grid
    _calibrationTargets.addAll([
      // Top row
      Offset(padding, padding),
      Offset(size.width / 2, padding),
      Offset(size.width - padding, padding),

      // Middle row
      Offset(padding, size.height / 2),
      Offset(size.width / 2, size.height / 2),
      Offset(size.width - padding, size.height / 2),

      // Bottom row
      Offset(padding, size.height - padding),
      Offset(size.width / 2, size.height - padding),
      Offset(size.width - padding, size.height - padding),
    ]);
  }

  void _startCalibration() {
    setState(() {
      _currentTargetIndex = 0;
      _calibrationPoints.clear();
      _isCollecting = false;
    });
    _collectNextPoint();
  }

  void _collectNextPoint() {
    if (_currentTargetIndex >= _calibrationTargets.length) {
      _finishCalibration();
      return;
    }

    setState(() {
      _isCollecting = true;
      _currentSamples.clear();
    });

    // Collect samples for 2 seconds
    final faceDetector = context.read<FaceDetectorService>();
    _collectionTimer = Timer.periodic(
      const Duration(milliseconds: 100),
          (timer) {
        final eyeData = faceDetector.currentEyeData;
        if (eyeData != null && eyeData.hasValidData) {
          final eyeCenter = eyeData.averageEyeCenter;
          if (eyeCenter != null) {
            _currentSamples.add(eyeCenter);
          }
        }
      },
    );

    // After 2 seconds, process the samples
    Timer(const Duration(seconds: 2), () {
      _collectionTimer?.cancel();
      _processSamples();
    });
  }

  void _processSamples() {
    if (_currentSamples.isEmpty) {
      // Skip this point if no samples collected
      _currentTargetIndex++;
      _collectNextPoint();
      return;
    }

    // Calculate average gaze position from samples
    double sumX = 0;
    double sumY = 0;
    for (final sample in _currentSamples) {
      sumX += sample.dx;
      sumY += sample.dy;
    }

    final avgGaze = Offset(
      sumX / _currentSamples.length,
      sumY / _currentSamples.length,
    );

    final calibrationPoint = CalibrationPoint(
      targetPosition: _calibrationTargets[_currentTargetIndex],
      gazePosition: avgGaze,
      samples: List.from(_currentSamples),
    );

    setState(() {
      _calibrationPoints.add(calibrationPoint);
      _currentTargetIndex++;
      _isCollecting = false;
    });

    // Move to next point
    Future.delayed(const Duration(milliseconds: 500), () {
      _collectNextPoint();
    });
  }

  void _finishCalibration() {
    // Calculate calibration parameters
    double offsetX = 0;
    double offsetY = 0;

    for (final point in _calibrationPoints) {
      offsetX += point.offset.dx;
      offsetY += point.offset.dy;
    }

    final avgOffset = Offset(
      offsetX / _calibrationPoints.length,
      offsetY / _calibrationPoints.length,
    );

    final calibrationData = CalibrationData(
      points: _calibrationPoints,
      offsetAdjustment: avgOffset,
      scaleFactor: 1.0,
    );

    // Save calibration
    context.read<CalibrationService>().saveCalibration(calibrationData);
    context.read<GazeTrackerService>().setCalibrationData(calibrationData);

    // Show success message and go back
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text('Calibration completed successfully!'),
        backgroundColor: Colors.green,
      ),
    );

    Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.black,
      appBar: AppBar(
        title: const Text('Calibration'),
        backgroundColor: Colors.black,
      ),
      body: Stack(
        children: [
          // Instructions
          if (_currentTargetIndex == 0 && !_isCollecting)
            Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  const Text(
                    'Calibration Instructions',
                    style: TextStyle(
                      color: Colors.white,
                      fontSize: 24,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(height: 20),
                  const Padding(
                    padding: EdgeInsets.symmetric(horizontal: 40),
                    child: Text(
                      'Look at each target point that appears on screen.\n'
                          'Keep your head still and focus on the target.\n'
                          'Each point will be collected for 2 seconds.',
                      style: TextStyle(
                        color: Colors.white70,
                        fontSize: 16,
                      ),
                      textAlign: TextAlign.center,
                    ),
                  ),
                  const SizedBox(height: 40),
                  ElevatedButton(
                    onPressed: _startCalibration,
                    style: ElevatedButton.styleFrom(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 40,
                        vertical: 15,
                      ),
                    ),
                    child: const Text(
                      'Start Calibration',
                      style: TextStyle(fontSize: 18),
                    ),
                  ),
                ],
              ),
            ),

          // Calibration targets
          if (_currentTargetIndex < _calibrationTargets.length)
            ...List.generate(_calibrationTargets.length, (index) {
              final target = _calibrationTargets[index];
              final isCurrent = index == _currentTargetIndex;
              final isCompleted = index < _currentTargetIndex;

              return Positioned(
                left: target.dx - 25,
                top: target.dy - 25,
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 300),
                  width: 50,
                  height: 50,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: isCompleted
                        ? Colors.green
                        : isCurrent
                        ? Colors.red
                        : Colors.white.withOpacity(0.3),
                    border: Border.all(
                      color: Colors.white,
                      width: isCurrent ? 3 : 1,
                    ),
                  ),
                  child: Center(
                    child: Container(
                      width: 15,
                      height: 15,
                      decoration: const BoxDecoration(
                        shape: BoxShape.circle,
                        color: Colors.white,
                      ),
                    ),
                  ),
                ),
              );
            }),

          // Progress indicator
          Positioned(
            top: 100,
            left: 0,
            right: 0,
            child: Center(
              child: Container(
                padding: const EdgeInsets.all(20),
                decoration: BoxDecoration(
                  color: Colors.black54,
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Text(
                  _isCollecting
                      ? 'Collecting... (${_currentTargetIndex + 1}/${_calibrationTargets.length})'
                      : 'Point ${_currentTargetIndex + 1}/${_calibrationTargets.length}',
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 18,
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
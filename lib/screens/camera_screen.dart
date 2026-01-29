import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:camera/camera.dart';
import '../services/camera_service.dart';
import '../services/face_detector_service.dart';
import '../services/gaze_tracker_service.dart';
import '../services/blink_detector_service.dart';
import '../widgets/face_overlay.dart';
import '../widgets/gaze_cursor.dart';

class CameraScreen extends StatefulWidget {
  const CameraScreen({Key? key}) : super(key: key);

  @override
  State<CameraScreen> createState() => _CameraScreenState();
}

class _CameraScreenState extends State<CameraScreen> {
  bool _showOverlay = true;

  @override
  void initState() {
    super.initState();
    _initializeCamera();
  }

  Future<void> _initializeCamera() async {
    final cameraService = context.read<CameraService>();
    final success = await cameraService.initialize();

    if (success && mounted) {
      _startImageProcessing();
    }
  }

  void _startImageProcessing() {
    final cameraService = context.read<CameraService>();
    final faceDetectorService = context.read<FaceDetectorService>();
    final gazeTrackerService = context.read<GazeTrackerService>();
    final blinkDetectorService = context.read<BlinkDetectorService>();

    cameraService.startImageStream((CameraImage image) {
      final rotation = cameraService.getCameraRotation();
      final screenSize = MediaQuery.of(context).size;

      // Process face detection
      faceDetectorService.processImage(image, rotation, screenSize).then((_) {
        // Get eye data and calculate gaze
        final eyeData = faceDetectorService.currentEyeData;
        if (eyeData != null) {
          gazeTrackerService.calculateGazePoint(eyeData, screenSize);
          blinkDetectorService.detectBlink(eyeData);
        }
      });
    });
  }

  @override
  void dispose() {
    context.read<CameraService>().stopImageStream();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.black,
      body: Consumer4<CameraService, FaceDetectorService, GazeTrackerService,
          BlinkDetectorService>(
        builder: (context, cameraService, faceDetector, gazeTracker,
            blinkDetector, child) {
          if (!cameraService.isInitialized) {
            return Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  const CircularProgressIndicator(),
                  const SizedBox(height: 20),
                  Text(
                    cameraService.errorMessage ?? 'Initializing camera...',
                    style: const TextStyle(color: Colors.white),
                  ),
                ],
              ),
            );
          }

          final controller = cameraService.controller!;
          final screenSize = MediaQuery.of(context).size;

          return Stack(
            children: [
              // Camera preview
              SizedBox(
                width: screenSize.width,
                height: screenSize.height,
                child: FittedBox(
                  fit: BoxFit.cover,
                  child: SizedBox(
                    width: controller.value.previewSize?.height ?? screenSize.width,
                    height: controller.value.previewSize?.width ?? screenSize.height,
                    child: CameraPreview(controller),
                  ),
                ),
              ),

              // Face overlay
              if (_showOverlay)
                FaceOverlay(
                  face: faceDetector.currentFace,
                  eyeData: faceDetector.currentEyeData,
                  screenSize: screenSize,
                ),

              // Gaze cursor
              if (gazeTracker.currentGazePoint != null)
                GazeCursor(
                  gazePoint: gazeTracker.currentGazePoint,
                  color: Colors.cyan,
                ),

              // Info panel
              Positioned(
                top: 50,
                left: 10,
                child: Container(
                  padding: const EdgeInsets.all(10),
                  decoration: BoxDecoration(
                    color: Colors.black54,
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Face: ${faceDetector.currentFace != null ? "✓" : "✗"}',
                        style: TextStyle(
                          color: faceDetector.currentFace != null
                              ? Colors.green
                              : Colors.red,
                          fontSize: 14,
                        ),
                      ),
                      Text(
                        'Calibrated: ${gazeTracker.isCalibrated ? "✓" : "✗"}',
                        style: TextStyle(
                          color: gazeTracker.isCalibrated
                              ? Colors.green
                              : Colors.orange,
                          fontSize: 14,
                        ),
                      ),
                      if (blinkDetector.lastDetectedBlink != BlinkType.none)
                        Text(
                          'Blink: ${blinkDetector.lastDetectedBlink.name}',
                          style: const TextStyle(
                            color: Colors.yellow,
                            fontSize: 14,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                    ],
                  ),
                ),
              ),

              // Controls
              Positioned(
                bottom: 30,
                left: 0,
                right: 0,
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                  children: [
                    // Toggle overlay
                    FloatingActionButton(
                      heroTag: 'overlay',
                      onPressed: () {
                        setState(() {
                          _showOverlay = !_showOverlay;
                        });
                      },
                      backgroundColor: Colors.white24,
                      child: Icon(
                        _showOverlay ? Icons.visibility : Icons.visibility_off,
                      ),
                    ),

                    // Calibration
                    FloatingActionButton.extended(
                      heroTag: 'calibrate',
                      onPressed: () {
                        Navigator.pushNamed(context, '/calibration');
                      },
                      backgroundColor: gazeTracker.isCalibrated
                          ? Colors.green
                          : Colors.orange,
                      icon: const Icon(Icons.center_focus_strong),
                      label: const Text('Calibrate'),
                    ),

                    // App Launcher
                    FloatingActionButton(
                      heroTag: 'launcher',
                      onPressed: () {
                        if (!gazeTracker.isCalibrated) {
                          ScaffoldMessenger.of(context).showSnackBar(
                            const SnackBar(
                              content: Text(
                                  'Please calibrate first before using the launcher'),
                              backgroundColor: Colors.orange,
                            ),
                          );
                          return;
                        }
                        Navigator.pushNamed(context, '/launcher');
                      },
                      backgroundColor: Colors.blue,
                      child: const Icon(Icons.apps),
                    ),
                  ],
                ),
              ),
            ],
          );
        },
      ),
    );
  }
}
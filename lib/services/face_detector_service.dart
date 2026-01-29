import 'package:camera/camera.dart';
import 'package:flutter/foundation.dart';
import 'package:google_mlkit_face_detection/google_mlkit_face_detection.dart';
import '../models/eye_data.dart';
import 'dart:ui' as ui;

class FaceDetectorService extends ChangeNotifier {
  final FaceDetector _faceDetector;
  Face? _currentFace;
  EyeData? _currentEyeData;
  bool _isProcessing = false;

  Face? get currentFace => _currentFace;
  EyeData? get currentEyeData => _currentEyeData;
  bool get isProcessing => _isProcessing;

  FaceDetectorService()
      : _faceDetector = FaceDetector(
    options: FaceDetectorOptions(
      enableLandmarks: true,
      enableContours: true,
      enableTracking: true,
      enableClassification: true,
    ),
  );

  Future<void> processImage(
      CameraImage image,
      int rotation,
      ui.Size screenSize,
      ) async {
    if (_isProcessing) return;
    _isProcessing = true;

    try {
      // Convert CameraImage to InputImage
      final inputImage = _convertCameraImage(image, rotation);

      if (inputImage == null) {
        _isProcessing = false;
        return;
      }

      // Detect faces
      final faces = await _faceDetector.processImage(inputImage);

      if (faces.isNotEmpty) {
        _currentFace = faces.first;
        _currentEyeData = _extractEyeData(_currentFace!, image, screenSize);
        notifyListeners();
      } else {
        _currentFace = null;
        _currentEyeData = null;
        notifyListeners();
      }
    } catch (e) {
      debugPrint('Error processing image: $e');
    } finally {
      _isProcessing = false;
    }
  }

  InputImage? _convertCameraImage(CameraImage image, int rotation) {
    try {
      final WriteBuffer allBytes = WriteBuffer();
      for (final Plane plane in image.planes) {
        allBytes.putUint8List(plane.bytes);
      }
      final bytes = allBytes.done().buffer.asUint8List();

      final imageSize = ui.Size(
        image.width.toDouble(),
        image.height.toDouble(),
      );

      final InputImageRotation imageRotation =
      InputImageRotation.values.byName('rotation${rotation}deg');

      final inputImageFormat =
          InputImageFormatValue.fromRawValue(image.format.raw) ??
              InputImageFormat.nv21;

      final planeData = image.planes.map((Plane plane) {
        return InputImageMetadata(
          size: imageSize,
          rotation: imageRotation,
          format: inputImageFormat,
          bytesPerRow: plane.bytesPerRow,
        );
      }).toList();

      return InputImage.fromBytes(
        bytes: bytes,
        metadata: InputImageMetadata(
          size: imageSize,
          rotation: imageRotation,
          format: inputImageFormat,
          bytesPerRow: image.planes.first.bytesPerRow,
        ),
      );
    } catch (e) {
      debugPrint('Error converting camera image: $e');
      return null;
    }
  }

  EyeData _extractEyeData(Face face, CameraImage image, ui.Size screenSize) {
    final leftEye = face.landmarks[FaceLandmarkType.leftEye];
    final rightEye = face.landmarks[FaceLandmarkType.rightEye];

    // Convert face coordinates to screen coordinates
    final scaleX = screenSize.width / image.width;
    final scaleY = screenSize.height / image.height;

    ui.Offset? leftEyeCenter;
    ui.Offset? rightEyeCenter;

    if (leftEye != null) {
      leftEyeCenter = ui.Offset(
        leftEye.position.x * scaleX,
        leftEye.position.y * scaleY,
      );
    }

    if (rightEye != null) {
      rightEyeCenter = ui.Offset(
        rightEye.position.x * scaleX,
        rightEye.position.y * scaleY,
      );
    }

    // Estimate eye openness (0 = closed, 1 = open)
    final leftEyeOpenness = face.leftEyeOpenProbability ?? 1.0;
    final rightEyeOpenness = face.rightEyeOpenProbability ?? 1.0;

    // Detect blinking (both eyes mostly closed)
    final isBlinking = (leftEyeOpenness < 0.2 && rightEyeOpenness < 0.2);

    return EyeData(
      leftEyeCenter: leftEyeCenter,
      rightEyeCenter: rightEyeCenter,
      leftEyeOpenness: leftEyeOpenness,
      rightEyeOpenness: rightEyeOpenness,
      isBlinking: isBlinking,
    );
  }

  @override
  void dispose() {
    _faceDetector.close();
    super.dispose();
  }
}
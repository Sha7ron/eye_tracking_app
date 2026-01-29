import 'package:camera/camera.dart';
import 'package:flutter/foundation.dart';
import 'package:permission_handler/permission_handler.dart';

class CameraService extends ChangeNotifier {
  CameraController? _controller;
  List<CameraDescription> _cameras = [];
  bool _isInitialized = false;
  String? _errorMessage;
  bool _isProcessing = false;

  CameraController? get controller => _controller;
  bool get isInitialized => _isInitialized;
  String? get errorMessage => _errorMessage;
  bool get isProcessing => _isProcessing;

  Future<bool> initialize() async {
    try {
      // Request camera permission
      final status = await Permission.camera.request();
      if (!status.isGranted) {
        _errorMessage = 'Camera permission denied';
        notifyListeners();
        return false;
      }

      // Get available cameras
      _cameras = await availableCameras();

      // Find front camera
      final frontCamera = _cameras.firstWhere(
            (camera) => camera.lensDirection == CameraLensDirection.front,
        orElse: () => _cameras.first,
      );

      // Initialize camera controller
      _controller = CameraController(
        frontCamera,
        ResolutionPreset.medium,
        enableAudio: false,
        imageFormatGroup: ImageFormatGroup.yuv420,
      );

      await _controller!.initialize();
      _isInitialized = true;
      _errorMessage = null;
      notifyListeners();
      return true;
    } catch (e) {
      _errorMessage = 'Failed to initialize camera: $e';
      _isInitialized = false;
      notifyListeners();
      return false;
    }
  }

  Future<void> startImageStream(Function(CameraImage) onImage) async {
    if (_controller == null || !_controller!.value.isInitialized) {
      return;
    }

    await _controller!.startImageStream((CameraImage image) {
      if (!_isProcessing) {
        _isProcessing = true;
        onImage(image);
        // Add a small delay to prevent overwhelming the processor
        Future.delayed(const Duration(milliseconds: 100), () {
          _isProcessing = false;
        });
      }
    });
  }

  Future<void> stopImageStream() async {
    if (_controller != null && _controller!.value.isStreamingImages) {
      await _controller!.stopImageStream();
      _isProcessing = false;
    }
  }

  Future<void> dispose() async {
    await stopImageStream();
    await _controller?.dispose();
    _controller = null;
    _isInitialized = false;
    super.dispose();
  }

  // Get camera rotation for ML Kit
  int getCameraRotation() {
    if (_controller == null) return 0;

    final camera = _controller!.description;
    final sensorOrientation = camera.sensorOrientation;

    // Front camera needs mirroring
    if (camera.lensDirection == CameraLensDirection.front) {
      return (360 - sensorOrientation) % 360;
    }
    return sensorOrientation;
  }
}
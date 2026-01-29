import 'package:flutter/foundation.dart';
import '../models/eye_data.dart';

enum BlinkType {
  none,
  single,
  double,
}

class BlinkDetectorService extends ChangeNotifier {
  static const double _blinkThreshold = 0.2;
  static const Duration _blinkDuration = Duration(milliseconds: 150);
  static const Duration _doubleBlinkWindow = Duration(milliseconds: 400);

  bool _wasBlinking = false;
  DateTime? _lastBlinkStart;
  DateTime? _lastBlinkEnd;
  int _blinkCount = 0;
  BlinkType _lastDetectedBlink = BlinkType.none;

  BlinkType get lastDetectedBlink => _lastDetectedBlink;
  int get blinkCount => _blinkCount;

  BlinkType detectBlink(EyeData eyeData) {
    final isBlinking = eyeData.averageOpenness < _blinkThreshold;
    final now = DateTime.now();

    BlinkType detectedBlink = BlinkType.none;

    // Blink started
    if (isBlinking && !_wasBlinking) {
      _lastBlinkStart = now;
      _wasBlinking = true;
    }
    // Blink ended
    else if (!isBlinking && _wasBlinking) {
      _lastBlinkEnd = now;
      _wasBlinking = false;

      // Check if it was a valid blink (not too long)
      if (_lastBlinkStart != null) {
        final blinkDuration = _lastBlinkEnd!.difference(_lastBlinkStart!);

        if (blinkDuration <= _blinkDuration) {
          _blinkCount++;

          // Check for double blink
          if (_blinkCount >= 2) {
            final timeSinceFirstBlink = now.difference(_lastBlinkStart!);
            if (timeSinceFirstBlink <= _doubleBlinkWindow) {
              detectedBlink = BlinkType.double;
              _lastDetectedBlink = BlinkType.double;
              _blinkCount = 0; // Reset after double blink
              notifyListeners();

              // Auto-reset after short delay
              Future.delayed(const Duration(milliseconds: 500), () {
                _lastDetectedBlink = BlinkType.none;
                notifyListeners();
              });
            }
          } else {
            // Single blink detected
            detectedBlink = BlinkType.single;
            _lastDetectedBlink = BlinkType.single;
            notifyListeners();

            // Auto-reset after short delay
            Future.delayed(const Duration(milliseconds: 500), () {
              _lastDetectedBlink = BlinkType.none;
              notifyListeners();
            });

            // Reset count if no second blink comes
            Future.delayed(_doubleBlinkWindow, () {
              if (_blinkCount == 1) {
                _blinkCount = 0;
              }
            });
          }
        }
      }
    }

    return detectedBlink;
  }

  void reset() {
    _wasBlinking = false;
    _lastBlinkStart = null;
    _lastBlinkEnd = null;
    _blinkCount = 0;
    _lastDetectedBlink = BlinkType.none;
    notifyListeners();
  }
}
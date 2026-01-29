import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../models/calibration_data.dart';

class CalibrationService extends ChangeNotifier {
  static const String _calibrationKey = 'eye_tracking_calibration';
  CalibrationData? _calibrationData;

  CalibrationData? get calibrationData => _calibrationData;
  bool get isCalibrated => _calibrationData?.isValid ?? false;

  Future<void> loadCalibration() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final jsonString = prefs.getString(_calibrationKey);

      if (jsonString != null) {
        _calibrationData = CalibrationData.fromJsonString(jsonString);
        notifyListeners();
      }
    } catch (e) {
      debugPrint('Error loading calibration: $e');
    }
  }

  Future<void> saveCalibration(CalibrationData data) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(_calibrationKey, data.toJsonString());
      _calibrationData = data;
      notifyListeners();
    } catch (e) {
      debugPrint('Error saving calibration: $e');
    }
  }

  Future<void> clearCalibration() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.remove(_calibrationKey);
      _calibrationData = null;
      notifyListeners();
    } catch (e) {
      debugPrint('Error clearing calibration: $e');
    }
  }
}
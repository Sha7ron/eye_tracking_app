import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';
import 'services/camera_service.dart';
import 'services/face_detector_service.dart';
import 'services/gaze_tracker_service.dart';
import 'services/blink_detector_service.dart';
import 'services/calibration_service.dart';
import 'screens/camera_screen.dart';
import 'screens/calibration_screen.dart';
import 'screens/app_launcher_screen.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();

  // Set preferred orientations
  await SystemChrome.setPreferredOrientations([
    DeviceOrientation.portraitUp,
  ]);

  runApp(const EyeTrackingApp());
}

class EyeTrackingApp extends StatelessWidget {
  const EyeTrackingApp({Key? key}) : super(key: key);

  @override
  Widget build(BuildContext context) {
    return MultiProvider(
      providers: [
        ChangeNotifierProvider(create: (_) => CameraService()),
        ChangeNotifierProvider(create: (_) => FaceDetectorService()),
        ChangeNotifierProvider(create: (_) => GazeTrackerService()),
        ChangeNotifierProvider(create: (_) => BlinkDetectorService()),
        ChangeNotifierProvider(create: (_) => CalibrationService()),
      ],
      child: MaterialApp(
        title: 'Eye Tracking App',
        debugShowCheckedModeBanner: false,
        theme: ThemeData(
          primarySwatch: Colors.blue,
          brightness: Brightness.dark,
          useMaterial3: true,
        ),
        initialRoute: '/',
        routes: {
          '/': (context) => const SplashScreen(),
          '/camera': (context) => const CameraScreen(),
          '/calibration': (context) => const CalibrationScreen(),
          '/launcher': (context) => const AppLauncherScreen(),
        },
      ),
    );
  }
}

class SplashScreen extends StatefulWidget {
  const SplashScreen({Key? key}) : super(key: key);

  @override
  State<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends State<SplashScreen> {
  @override
  void initState() {
    super.initState();
    _initialize();
  }

  Future<void> _initialize() async {
    // Load calibration data
    await context.read<CalibrationService>().loadCalibration();

    final calibrationData = context.read<CalibrationService>().calibrationData;
    if (calibrationData != null) {
      context.read<GazeTrackerService>().setCalibrationData(calibrationData);
    }

    // Navigate to camera screen after a short delay
    await Future.delayed(const Duration(seconds: 2));
    if (mounted) {
      Navigator.pushReplacementNamed(context, '/camera');
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Container(
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [
              Colors.blue.shade900,
              Colors.purple.shade900,
            ],
          ),
        ),
        child: Center(
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(
                Icons.remove_red_eye,
                size: 100,
                color: Colors.white.withOpacity(0.9),
              ),
              const SizedBox(height: 30),
              const Text(
                'Eye Tracking App',
                style: TextStyle(
                  color: Colors.white,
                  fontSize: 32,
                  fontWeight: FontWeight.bold,
                ),
              ),
              const SizedBox(height: 10),
              const Text(
                'Control your phone with your eyes',
                style: TextStyle(
                  color: Colors.white70,
                  fontSize: 16,
                ),
              ),
              const SizedBox(height: 50),
              const CircularProgressIndicator(
                color: Colors.white,
              ),
            ],
          ),
        ),
      ),
    );
  }
}
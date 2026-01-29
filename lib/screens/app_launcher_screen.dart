import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../services/gaze_tracker_service.dart';
import '../services/blink_detector_service.dart';
import '../widgets/app_icon_widget.dart';
import '../widgets/gaze_cursor.dart';

class AppLauncherScreen extends StatefulWidget {
  const AppLauncherScreen({Key? key}) : super(key: key);

  @override
  State<AppLauncherScreen> createState() => _AppLauncherScreenState();
}

class _AppLauncherScreenState extends State<AppLauncherScreen> {
  final List<GlobalKey<AppIconWidgetState>> _appKeys = [];
  final List<Rect> _appBounds = [];
  int? _hoveredAppIndex;

  final List<AppInfo> _apps = [
    AppInfo(
      icon: Icons.camera_alt,
      label: 'Camera',
      color: Colors.blue,
    ),
    AppInfo(
      icon: Icons.photo,
      label: 'Gallery',
      color: Colors.purple,
    ),
    AppInfo(
      icon: Icons.message,
      label: 'Messages',
      color: Colors.green,
    ),
    AppInfo(
      icon: Icons.phone,
      label: 'Phone',
      color: Colors.teal,
    ),
    AppInfo(
      icon: Icons.email,
      label: 'Email',
      color: Colors.red,
    ),
    AppInfo(
      icon: Icons.music_note,
      label: 'Music',
      color: Colors.orange,
    ),
    AppInfo(
      icon: Icons.settings,
      label: 'Settings',
      color: Colors.grey,
    ),
    AppInfo(
      icon: Icons.calendar_today,
      label: 'Calendar',
      color: Colors.indigo,
    ),
  ];

  @override
  void initState() {
    super.initState();
    _appKeys.addAll(List.generate(_apps.length, (_) => GlobalKey()));

    // Update app bounds after first frame
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _updateAppBounds();
    });
  }

  void _updateAppBounds() {
    _appBounds.clear();
    for (final key in _appKeys) {
      final RenderBox? box = key.currentContext?.findRenderObject() as RenderBox?;
      if (box != null) {
        final position = box.localToGlobal(Offset.zero);
        final size = box.size;
        _appBounds.add(Rect.fromLTWH(
          position.dx,
          position.dy,
          size.width,
          size.height,
        ));
      }
    }
  }

  void _checkGazeIntersection(Offset gazePosition) {
    int? newHoveredIndex;

    for (int i = 0; i < _appBounds.length; i++) {
      if (_appBounds[i].contains(gazePosition)) {
        newHoveredIndex = i;
        break;
      }
    }

    if (newHoveredIndex != _hoveredAppIndex) {
      // Exit previous app
      if (_hoveredAppIndex != null) {
        _appKeys[_hoveredAppIndex!].currentState?.onGazeExit();
      }

      // Enter new app
      if (newHoveredIndex != null) {
        _appKeys[newHoveredIndex].currentState?.onGazeEnter();
      }

      setState(() {
        _hoveredAppIndex = newHoveredIndex;
      });
    }
  }

  void _openApp(String appLabel) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: Text('Opening $appLabel'),
        content: Text('This would open the $appLabel app.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('OK'),
          ),
        ],
      ),
    );
  }

  void _handleBlink(BlinkType blinkType) {
    if (blinkType == BlinkType.double) {
      // Double blink to exit
      Navigator.pop(context);
    } else if (blinkType == BlinkType.single && _hoveredAppIndex != null) {
      // Single blink to activate hovered app
      _openApp(_apps[_hoveredAppIndex!].label);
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
              Colors.purple.shade900,
              Colors.blue.shade900,
            ],
          ),
        ),
        child: SafeArea(
          child: Consumer2<GazeTrackerService, BlinkDetectorService>(
            builder: (context, gazeTracker, blinkDetector, child) {
              // Update gaze intersection
              if (gazeTracker.currentGazePoint != null) {
                WidgetsBinding.instance.addPostFrameCallback((_) {
                  _checkGazeIntersection(
                    gazeTracker.currentGazePoint!.screenPosition,
                  );
                });
              }

              // Handle blinks
              if (blinkDetector.lastDetectedBlink != BlinkType.none) {
                WidgetsBinding.instance.addPostFrameCallback((_) {
                  _handleBlink(blinkDetector.lastDetectedBlink);
                });
              }

              return Stack(
                children: [
                  // App grid
                  Column(
                    children: [
                      // Header
                      Padding(
                        padding: const EdgeInsets.all(20),
                        child: Row(
                          children: [
                            IconButton(
                              icon: const Icon(Icons.arrow_back,
                                  color: Colors.white),
                              onPressed: () => Navigator.pop(context),
                            ),
                            const SizedBox(width: 10),
                            const Text(
                              'Eye Tracking Launcher',
                              style: TextStyle(
                                color: Colors.white,
                                fontSize: 24,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                          ],
                        ),
                      ),

                      // Instructions
                      Container(
                        margin: const EdgeInsets.symmetric(
                            horizontal: 20, vertical: 10),
                        padding: const EdgeInsets.all(15),
                        decoration: BoxDecoration(
                          color: Colors.white.withOpacity(0.1),
                          borderRadius: BorderRadius.circular(10),
                        ),
                        child: const Text(
                          'Look at an app to select it (2 sec)\n'
                              'Single blink to open • Double blink to exit',
                          style: TextStyle(
                            color: Colors.white,
                            fontSize: 14,
                          ),
                          textAlign: TextAlign.center,
                        ),
                      ),

                      // App grid
                      Expanded(
                        child: GridView.builder(
                          padding: const EdgeInsets.all(20),
                          gridDelegate:
                          const SliverGridDelegateWithFixedCrossAxisCount(
                            crossAxisCount: 2,
                            crossAxisSpacing: 20,
                            mainAxisSpacing: 20,
                            childAspectRatio: 1.2,
                          ),
                          itemCount: _apps.length,
                          itemBuilder: (context, index) {
                            return AppIconWidget(
                              key: _appKeys[index],
                              icon: _apps[index].icon,
                              label: _apps[index].label,
                              color: _apps[index].color,
                              onActivate: () => _openApp(_apps[index].label),
                            );
                          },
                        ),
                      ),
                    ],
                  ),

                  // Gaze cursor
                  if (gazeTracker.currentGazePoint != null)
                    GazeCursor(
                      gazePoint: gazeTracker.currentGazePoint,
                      color: Colors.white,
                      size: 40,
                    ),

                  // Blink indicator
                  if (blinkDetector.lastDetectedBlink != BlinkType.none)
                    Positioned(
                      top: 100,
                      right: 20,
                      child: Container(
                        padding: const EdgeInsets.all(10),
                        decoration: BoxDecoration(
                          color: Colors.yellow,
                          borderRadius: BorderRadius.circular(10),
                        ),
                        child: Text(
                          '${blinkDetector.lastDetectedBlink.name.toUpperCase()} BLINK',
                          style: const TextStyle(
                            color: Colors.black,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ),
                    ),
                ],
              );
            },
          ),
        ),
      ),
    );
  }
}

class AppInfo {
  final IconData icon;
  final String label;
  final Color color;

  AppInfo({
    required this.icon,
    required this.label,
    required this.color,
  });
}
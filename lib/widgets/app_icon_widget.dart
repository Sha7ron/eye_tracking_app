import 'package:flutter/material.dart';
import 'dart:async';

class AppIconWidget extends StatefulWidget {
  final IconData icon;
  final String label;
  final Color color;
  final VoidCallback onActivate;
  final Duration dwellTime;

  const AppIconWidget({
    Key? key,
    required this.icon,
    required this.label,
    required this.color,
    required this.onActivate,
    this.dwellTime = const Duration(seconds: 2),
  }) : super(key: key);

  @override
  State<AppIconWidget> createState() => AppIconWidgetState();
}

class AppIconWidgetState extends State<AppIconWidget>
    with SingleTickerProviderStateMixin {
  bool _isHovered = false;
  Timer? _dwellTimer;
  double _progress = 0.0;
  late AnimationController _animationController;

  @override
  void initState() {
    super.initState();
    _animationController = AnimationController(
      vsync: this,
      duration: widget.dwellTime,
    )..addListener(() {
      setState(() {
        _progress = _animationController.value;
      });
    });
  }

  @override
  void dispose() {
    _dwellTimer?.cancel();
    _animationController.dispose();
    super.dispose();
  }

  void onGazeEnter() {
    if (_isHovered) return;

    setState(() {
      _isHovered = true;
    });

    _animationController.forward(from: 0.0);

    _dwellTimer = Timer(widget.dwellTime, () {
      widget.onActivate();
      reset();
    });
  }

  void onGazeExit() {
    if (!_isHovered) return;

    setState(() {
      _isHovered = false;
      _progress = 0.0;
    });

    _dwellTimer?.cancel();
    _animationController.reset();
  }

  void reset() {
    setState(() {
      _isHovered = false;
      _progress = 0.0;
    });
    _dwellTimer?.cancel();
    _animationController.reset();
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(20),
        color: _isHovered
            ? widget.color.withOpacity(0.2)
            : Colors.white.withOpacity(0.1),
        border: Border.all(
          color: _isHovered ? widget.color : Colors.white.withOpacity(0.3),
          width: _isHovered ? 3 : 1,
        ),
      ),
      child: Stack(
        children: [
          // Progress indicator
          if (_isHovered && _progress > 0)
            Positioned.fill(
              child: ClipRRect(
                borderRadius: BorderRadius.circular(20),
                child: LinearProgressIndicator(
                  value: _progress,
                  backgroundColor: Colors.transparent,
                  valueColor: AlwaysStoppedAnimation<Color>(
                    widget.color.withOpacity(0.3),
                  ),
                ),
              ),
            ),

          // Icon and label
          Center(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(
                  widget.icon,
                  size: 50,
                  color: _isHovered ? widget.color : Colors.white,
                ),
                const SizedBox(height: 8),
                Text(
                  widget.label,
                  style: TextStyle(
                    color: _isHovered ? widget.color : Colors.white,
                    fontSize: 14,
                    fontWeight:
                    _isHovered ? FontWeight.bold : FontWeight.normal,
                  ),
                  textAlign: TextAlign.center,
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
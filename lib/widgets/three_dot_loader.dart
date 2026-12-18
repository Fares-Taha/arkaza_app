import 'package:flutter/material.dart';

class ThreeDotLoader extends StatefulWidget {
  final Color color;
  final double dotSize;
  final Duration animationDuration;

  const ThreeDotLoader({
    super.key,
    required this.color,
    this.dotSize = 4,
    this.animationDuration = const Duration(milliseconds: 600),
  });

  @override
  State<ThreeDotLoader> createState() => _ThreeDotLoaderState();
}

class _ThreeDotLoaderState extends State<ThreeDotLoader>
    with TickerProviderStateMixin {
  late AnimationController _controller;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      duration: widget.animationDuration,
      vsync: this,
    )..repeat();
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: 20,
      height: 10,
      child: AnimatedBuilder(
        animation: _controller,
        builder: (context, child) {
          return Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              _buildDot(0),
              const SizedBox(width: 4),
              _buildDot(1),
              const SizedBox(width: 4),
              _buildDot(2),
            ],
          );
        },
      ),
    );
  }

  Widget _buildDot(int index) {
    final progress = _controller.value;
    final animationStart = index * 0.15;
    final animationEnd = animationStart + 0.5;

    double opacity = 0.3;
    if (progress >= animationStart && progress <= animationEnd) {
      opacity = 0.3 + (0.7 * ((progress - animationStart) / 0.5));
    } else if (progress > animationEnd) {
      opacity = 0.3 + (0.7 * ((1 - progress + animationStart) / 0.5));
    }

    return Opacity(
      opacity: opacity.clamp(0.3, 1.0),
      child: Container(
        width: widget.dotSize,
        height: widget.dotSize,
        decoration: BoxDecoration(
          color: widget.color,
          shape: BoxShape.circle,
        ),
      ),
    );
  }
}

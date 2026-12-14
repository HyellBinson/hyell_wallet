import 'dart:math' as math;

import 'package:flutter/material.dart';

class HyellLoader extends StatefulWidget {
  final double size;
  final bool showLabel;
  final String label;
  final Color color;

  const HyellLoader({
    super.key,
    this.size = 64,
    this.showLabel = false,
    this.label = 'Loading...',
    this.color = const Color(0xFF00C853),
  });

  @override
  State<HyellLoader> createState() => _HyellLoaderState();
}

class _HyellLoaderState extends State<HyellLoader>
    with TickerProviderStateMixin {
  late final AnimationController _rotationController;
  late final AnimationController _pulseController;
  late final Animation<double> _pulseAnimation;

  @override
  void initState() {
    super.initState();

    _rotationController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1400),
    )..repeat();

    _pulseController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 900),
    )..repeat(reverse: true);

    _pulseAnimation = Tween<double>(begin: 0.88, end: 1.0).animate(
      CurvedAnimation(parent: _pulseController, curve: Curves.easeInOut),
    );
  }

  @override
  void dispose() {
    _rotationController.dispose();
    _pulseController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final logoSize = widget.size * 0.55;

    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        SizedBox(
          width: widget.size,
          height: widget.size,
          child: Stack(
            alignment: Alignment.center,
            children: [
              RotationTransition(
                turns: _rotationController,
                child: CustomPaint(
                  size: Size.square(widget.size),
                  painter: _HyellRingPainter(widget.color),
                ),
              ),
              ScaleTransition(
                scale: _pulseAnimation,
                child: Image.asset(
                  'assets/images/hyell_logo_loader.png',
                  width: logoSize,
                  height: logoSize,
                  fit: BoxFit.contain,
                ),
              ),
            ],
          ),
        ),
        if (widget.showLabel) ...[
          const SizedBox(height: 12),
          Text(
            widget.label,
            style: TextStyle(
              color: widget.color,
              fontSize: 13,
              fontWeight: FontWeight.w600,
              letterSpacing: 0.4,
            ),
          ),
        ],
      ],
    );
  }
}

class _HyellRingPainter extends CustomPainter {
  final Color color;

  _HyellRingPainter(this.color);

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    final radius = size.width / 2 - 3;
    final rect = Rect.fromCircle(center: center, radius: radius);

    final backgroundPaint = Paint()
      ..color = color.withValues(alpha: 0.12)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2.5;

    canvas.drawCircle(center, radius, backgroundPaint);

    final arcPaint = Paint()
      ..shader = SweepGradient(
        colors: [color.withValues(alpha: 0), color, Colors.white],
      ).createShader(rect)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2.8
      ..strokeCap = StrokeCap.round;

    canvas.drawArc(rect, -math.pi / 2, math.pi * 1.25, false, arcPaint);
  }

  @override
  bool shouldRepaint(covariant _HyellRingPainter oldDelegate) {
    return oldDelegate.color != color;
  }
}

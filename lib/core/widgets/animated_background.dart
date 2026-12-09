import 'package:flutter/material.dart';
import 'dart:math' as math;

class AnimatedBackground extends StatefulWidget {
  final Widget child;
  const AnimatedBackground({super.key, required this.child});

  @override
  State<AnimatedBackground> createState() => _AnimatedBackgroundState();
}

class _AnimatedBackgroundState extends State<AnimatedBackground> with SingleTickerProviderStateMixin {
  late AnimationController _controller;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 10),
    )..repeat();
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Stack(
        children: [
          // Градиентный фон
          Container(
            decoration: const BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: [
                  Color(0xFF0F172A), // Темно-синий (почти черный)
                  Color(0xFF1E3A8A), // Насыщенный синий
                  Color(0xFF0F172A),
                ],
              ),
            ),
          ),
          // Анимированные круги (паттерн)
          AnimatedBuilder(
            animation: _controller,
            builder: (context, child) {
              return CustomPaint(
                painter: _BackgroundPainter(_controller.value),
                size: MediaQuery.of(context).size,
              );
            },
          ),
          // Контент поверх фона
          widget.child,
        ],
      ),
    );
  }
}

class _BackgroundPainter extends CustomPainter {
  final double animationValue;

  _BackgroundPainter(this.animationValue);

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2.0;

    // Рисуем несколько плавающих кругов
    for (int i = 0; i < 5; i++) {
      final progress = (animationValue + (i * 0.2)) % 1.0;
      final radius = 50.0 + (i * 80.0);

      // Движение по кругу
      final x = size.width / 2 + math.cos(progress * math.pi * 2) * 200;
      final y = size.height / 2 + math.sin(progress * math.pi * 2) * 200;

      paint.color = Colors.white.withOpacity(0.03 + (i * 0.01));
      canvas.drawCircle(Offset(x, y), radius, paint);

      // Внутренний круг
      paint.color = Colors.blueAccent.withOpacity(0.02);
      canvas.drawCircle(Offset(x, y), radius - 20, paint);
    }
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => true;
}
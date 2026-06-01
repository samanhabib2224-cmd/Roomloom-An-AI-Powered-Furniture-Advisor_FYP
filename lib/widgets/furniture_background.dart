// ignore_for_file: deprecated_member_use

import 'dart:math';
import 'package:flutter/material.dart';
import 'package:flutter/cupertino.dart';

class FurnitureBackground extends StatefulWidget {
  const FurnitureBackground({super.key});

  @override
  State<FurnitureBackground> createState() => _FurnitureBackgroundState();
}

class _FurnitureBackgroundState extends State<FurnitureBackground>
    with SingleTickerProviderStateMixin {
  late AnimationController _controller;
  final List<_Bubble> _bubbles = [];
  final Random _random = Random();

  @override
  void initState() {
    super.initState();
    _controller =
        AnimationController(vsync: this, duration: const Duration(hours: 1))
          ..addListener(_updateBubbles)
          ..repeat();

    // create 7-10 furniture bubbles
    for (int i = 0; i < 10; i++) {
      _bubbles.add(
        _Bubble(
          position: Offset(_random.nextDouble(), _random.nextDouble()),
          velocity: Offset(
            (_random.nextDouble() - 0.5) * 0.3,
            (_random.nextDouble() - 0.5) * 0.3,
          ),
          size: 80 + _random.nextDouble() * 70,
          icon: _getRandomFurnitureIcon(),
        ),
      );
    }
  }

  IconData _getRandomFurnitureIcon() {
    final icons = [
      Icons.chair_alt_rounded,
      Icons.bed_rounded,
      Icons.table_bar_rounded,
      Icons.weekend_rounded,
      CupertinoIcons.bed_double,
      Icons.chair,
    ];
    return icons[_random.nextInt(icons.length)];
  }

  void _updateBubbles() {
    for (var bubble in _bubbles) {
      bubble.position += bubble.velocity * 0.01;

      // bounce on edges
      if (bubble.position.dx < 0 || bubble.position.dx > 1) {
        bubble.velocity = Offset(-bubble.velocity.dx, bubble.velocity.dy);
      }
      if (bubble.position.dy < 0 || bubble.position.dy > 1) {
        bubble.velocity = Offset(bubble.velocity.dx, -bubble.velocity.dy);
      }
    }
    setState(() {});
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final themeColor = Theme.of(context).primaryColor.withOpacity(0.1);

    return CustomPaint(
      painter: _FurnitureBubblePainter(bubbles: _bubbles, color: themeColor),
      child: Container(),
    );
  }
}

class _FurnitureBubblePainter extends CustomPainter {
  final List<_Bubble> bubbles;
  final Color color;

  _FurnitureBubblePainter({required this.bubbles, required this.color});

  @override
  void paint(Canvas canvas, Size size) {
    final Paint outlinePaint = Paint()
      ..color = Colors.white.withOpacity(0.4)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2;

    final textPainter = TextPainter(textDirection: TextDirection.ltr);

    for (var bubble in bubbles) {
      final Offset center = Offset(
        bubble.position.dx * size.width,
        bubble.position.dy * size.height,
      );

      // Glossy gradient fill (bubble look)
      final gradient = RadialGradient(
        colors: [
          Colors.white.withOpacity(0.25),
          color.withOpacity(0.12),
          color.withOpacity(0.25),
        ],
        stops: const [0.1, 0.6, 1.0],
      );

      final rect = Rect.fromCircle(center: center, radius: bubble.size / 2);
      final Paint gradientPaint = Paint()..shader = gradient.createShader(rect);

      // Bubble body + outline
      canvas.drawCircle(center, bubble.size / 2, gradientPaint);
      canvas.drawCircle(center, bubble.size / 2, outlinePaint);

      // Subtle furniture icon
      final icon = TextSpan(
        text: String.fromCharCode(bubble.icon.codePoint),
        style: TextStyle(
          fontSize: bubble.size / 3,
          fontFamily: bubble.icon.fontFamily,
          color: color.withOpacity(0.35),
        ),
      );
      textPainter.text = icon;
      textPainter.layout();
      textPainter.paint(
        canvas,
        Offset(
          center.dx - textPainter.width / 2,
          center.dy - textPainter.height / 2,
        ),
      );
    }
  }

  @override
  bool shouldRepaint(CustomPainter oldDelegate) => true;
}

class _Bubble {
  Offset position;
  Offset velocity;
  final double size;
  final IconData icon;

  _Bubble({
    required this.position,
    required this.velocity,
    required this.size,
    required this.icon,
  });
}

import 'package:flutter/material.dart';

class SpeechBubble extends StatelessWidget {
  final String text;
  final Gradient gradient;

  /// Tail offset as fraction of width (0.0 = left edge, 1.0 = right edge).
  final double tailOffsetX;

  const SpeechBubble({
    super.key,
    required this.text,
    required this.gradient,
    this.tailOffsetX = 0.15, // default ~15% from left
  });

  @override
  Widget build(BuildContext context) {
    return CustomPaint(
      painter: _SpeechBubblePainter(gradient, tailOffsetX),
      child: Container(
        padding: const EdgeInsets.only(left: 20, right: 20, top:20, bottom: 35),
        constraints: const BoxConstraints(minWidth: 200, maxWidth: 280),
        child: Text(
          text,
          style: const TextStyle(
            color: Colors.white,
            fontSize: 16,
          ),
          textAlign: TextAlign.center,
        ),
      ),
    );
  }
}

class _SpeechBubblePainter extends CustomPainter {
  final Gradient gradient;
  final double tailOffsetX;

  _SpeechBubblePainter(this.gradient, this.tailOffsetX);

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..shader = gradient.createShader(Rect.fromLTWH(0, 0, size.width, size.height));

    final path = Path();

    // Rounded rectangle bubble body
    final bubbleRRect = RRect.fromRectAndRadius(
      Rect.fromLTWH(0, 0, size.width, size.height - 20),
      const Radius.circular(16),
    );
    path.addRRect(bubbleRRect);

    // Tail
    final tailBaseX = size.width * tailOffsetX;
    const tailWidth = 35.0;

    path..moveTo(tailBaseX, size.height - 30) // start of tail at bubble bottom
    ..lineTo(tailBaseX + tailWidth / 2, size.height) // angled tip
    ..lineTo(tailBaseX - tailWidth / 2, size.height - 20) // other side
    ..close();

    canvas.drawPath(path, paint);
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => true;
}

import 'package:flutter/material.dart';

class MicWaveButton extends StatefulWidget {
  final double size;
  final VoidCallback? onTap;
  final Widget micIcon;
  final Color buttonColor;
  final double padding; // space between button and waves

  const MicWaveButton({
    Key? key,
    this.size = 100,
    this.onTap,
    required this.micIcon,
    this.buttonColor = Colors.white,
    this.padding = 10,
  }) : super(key: key);

  @override
  _MicWaveButtonState createState() => _MicWaveButtonState();
}

class _MicWaveButtonState extends State<MicWaveButton>
    with SingleTickerProviderStateMixin {
  late AnimationController _controller;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 2),
    )..repeat(reverse: true); // pulsate in and out
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: widget.onTap,
      child: SizedBox(
        width: widget.size,
        height: widget.size,
        child: Stack(
          alignment: Alignment.center,
          children: [
            AnimatedBuilder(
              animation: _controller,
              builder: (context, child) {
                return CustomPaint(
                  painter: WavePainter(
                    progress: _controller.value,
                    waveCount: 3,
                    waveColor: Colors.blue,
                    innerRadius: widget.size / 2 - widget.padding,
                  ),
                  child: const SizedBox.expand(),
                );
              },
            ),
            Container(
              width: widget.size - widget.padding * 2,
              height: widget.size - widget.padding * 2,
              decoration: BoxDecoration(
                color: widget.buttonColor,
                shape: BoxShape.circle,
              ),
              child: Center(child: widget.micIcon),
            ),
          ],
        ),
      ),
    );
  }
}

class WavePainter extends CustomPainter {
  final double progress;
  final int waveCount;
  final Color waveColor;
  final double innerRadius; // waves start from this radius

  WavePainter({
    required this.progress,
    this.waveCount = 3,
    this.waveColor = Colors.blue,
    required this.innerRadius,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    final maxRadius = size.width / 2;

    for (int i = 0; i < waveCount; i++) {
      final waveProgress = ((progress + i / waveCount) % 1.0);

      // radius starts from innerRadius and goes to maxRadius
      final radius = innerRadius + waveProgress * (maxRadius - innerRadius);

      // Background fill between waves
      final fillPaint = Paint()
        ..color = waveColor.withOpacity((1 - waveProgress) * 0.2)
        ..style = PaintingStyle.fill;
      canvas.drawCircle(center, radius, fillPaint);

      // Wave stroke
      final strokePaint = Paint()
        ..color = waveColor.withOpacity(1 - waveProgress)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 3;
      canvas.drawCircle(center, radius, strokePaint);
    }
  }

  @override
  bool shouldRepaint(covariant WavePainter oldDelegate) => true;
}

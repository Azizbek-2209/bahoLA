import 'package:flutter/material.dart';

class ScannerOverlay extends StatefulWidget {
  const ScannerOverlay({super.key, required this.ready});

  final bool ready;

  @override
  State<ScannerOverlay> createState() => _ScannerOverlayState();
}

class _ScannerOverlayState extends State<ScannerOverlay>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 1400),
  )..repeat(reverse: true);

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final color = widget.ready ? Colors.greenAccent : Colors.white;
    return IgnorePointer(
      child: AnimatedBuilder(
        animation: _controller,
        builder: (context, _) {
          return CustomPaint(
            painter: _OverlayPainter(
              color: color,
              progress: _controller.value,
              ready: widget.ready,
            ),
            child: const SizedBox.expand(),
          );
        },
      ),
    );
  }
}

class _OverlayPainter extends CustomPainter {
  _OverlayPainter(
      {required this.color, required this.progress, required this.ready});

  final Color color;
  final double progress;
  final bool ready;

  @override
  void paint(Canvas canvas, Size size) {
    final rect = Rect.fromLTWH(size.width * .08, size.height * .13,
        size.width * .84, size.height * .67);
    final outside = Path()..addRect(Offset.zero & size);
    final inside = Path()
      ..addRRect(RRect.fromRectAndRadius(rect, const Radius.circular(8)));
    final shade = Paint()..color = Colors.black.withValues(alpha: .48);
    canvas.drawPath(
        Path.combine(PathOperation.difference, outside, inside), shade);

    final border = Paint()
      ..color = color.withValues(alpha: ready ? 1 : .78)
      ..style = PaintingStyle.stroke
      ..strokeWidth = ready ? 3 : 2;
    canvas.drawRRect(
        RRect.fromRectAndRadius(rect, const Radius.circular(8)), border);

    final corner = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = 5
      ..strokeCap = StrokeCap.round;
    const length = 34.0;
    canvas.drawLine(
        rect.topLeft, rect.topLeft + const Offset(length, 0), corner);
    canvas.drawLine(
        rect.topLeft, rect.topLeft + const Offset(0, length), corner);
    canvas.drawLine(
        rect.topRight, rect.topRight + const Offset(-length, 0), corner);
    canvas.drawLine(
        rect.topRight, rect.topRight + const Offset(0, length), corner);
    canvas.drawLine(
        rect.bottomLeft, rect.bottomLeft + const Offset(length, 0), corner);
    canvas.drawLine(
        rect.bottomLeft, rect.bottomLeft + const Offset(0, -length), corner);
    canvas.drawLine(
        rect.bottomRight, rect.bottomRight + const Offset(-length, 0), corner);
    canvas.drawLine(
        rect.bottomRight, rect.bottomRight + const Offset(0, -length), corner);

    final scanPaint = Paint()
      ..color = color.withValues(alpha: .35)
      ..strokeWidth = 2;
    final y = rect.top + rect.height * progress;
    canvas.drawLine(
        Offset(rect.left + 16, y), Offset(rect.right - 16, y), scanPaint);
  }

  @override
  bool shouldRepaint(covariant _OverlayPainter oldDelegate) {
    return oldDelegate.progress != progress ||
        oldDelegate.ready != ready ||
        oldDelegate.color != color;
  }
}

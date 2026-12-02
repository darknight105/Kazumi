import 'package:flutter/material.dart';

/// Icon for "play in an external player": a screen with a play triangle,
/// and an arrow leaving it from the top-right corner.
class ExternalPlayIcon extends StatelessWidget {
  const ExternalPlayIcon({super.key, this.size = 24, this.color});

  final double size;
  final Color? color;

  @override
  Widget build(BuildContext context) {
    final iconTheme = IconTheme.of(context);
    return SizedBox.square(
      dimension: size,
      child: CustomPaint(
        painter: _ExternalPlayPainter(
          color ?? iconTheme.color ?? Colors.white,
        ),
      ),
    );
  }
}

class _ExternalPlayPainter extends CustomPainter {
  _ExternalPlayPainter(this.color);

  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    // Drawn on a 24 x 24 grid, like Material icons.
    canvas.scale(size.width / 24, size.height / 24);
    final stroke = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;

    // Screen, left open at the top-right corner for the arrow.
    final frame = Path()
      ..moveTo(11, 4)
      ..lineTo(7, 4)
      ..quadraticBezierTo(4, 4, 4, 7)
      ..lineTo(4, 17)
      ..quadraticBezierTo(4, 20, 7, 20)
      ..lineTo(17, 20)
      ..quadraticBezierTo(20, 20, 20, 17)
      ..lineTo(20, 13);
    canvas.drawPath(frame, stroke);

    // Arrow out of the corner.
    canvas.drawLine(const Offset(13.5, 10.5), const Offset(20, 4), stroke);
    final head = Path()
      ..moveTo(15, 4)
      ..lineTo(20, 4)
      ..lineTo(20, 9);
    canvas.drawPath(head, stroke);

    // Play triangle.
    final play = Path()
      ..moveTo(8, 10.5)
      ..lineTo(8, 16.5)
      ..lineTo(13, 13.5)
      ..close();
    canvas.drawPath(
      play,
      Paint()
        ..color = color
        ..style = PaintingStyle.fill
        ..strokeJoin = StrokeJoin.round,
    );
  }

  @override
  bool shouldRepaint(_ExternalPlayPainter oldDelegate) =>
      oldDelegate.color != color;
}

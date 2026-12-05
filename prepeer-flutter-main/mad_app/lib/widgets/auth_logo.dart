import 'package:flutter/material.dart';

class AuthLogoPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final paint1 = Paint()
      ..color = const Color(0xFF1E3A8A)
      ..style = PaintingStyle.stroke
      ..strokeWidth = size.width * 0.11
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;
    final paint2 = Paint()
      ..color = const Color(0xFFD97706)
      ..style = PaintingStyle.stroke
      ..strokeWidth = size.width * 0.11
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;

    canvas.save();
    canvas.scale(size.width / 24.0, size.height / 24.0);

    final path1 = Path()
      ..moveTo(5, 21)
      ..lineTo(5, 3)
      ..lineTo(11, 3)
      ..arcToPoint(const Offset(11, 11),
          radius: const Radius.circular(4), largeArc: false, clockwise: true)
      ..lineTo(5, 11);
    canvas.drawPath(path1, paint1);

    final path2 = Path()
      ..moveTo(12, 21)
      ..lineTo(12, 13)
      ..lineTo(18, 13)
      ..arcToPoint(const Offset(18, 5),
          radius: const Radius.circular(4), largeArc: false, clockwise: false)
      ..lineTo(12, 5);
    canvas.drawPath(path2, paint2);

    canvas.restore();
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}
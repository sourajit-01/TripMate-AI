import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

class TripMateSplash extends StatelessWidget {
  const TripMateSplash({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xff08152a),
      body: Center(
        child: TweenAnimationBuilder<double>(
          tween: Tween(begin: 0, end: 1),
          duration: const Duration(milliseconds: 250),
          builder: (context, value, child) {
            return Opacity(opacity: value, child: child);
          },
          child: const Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              SizedBox(
                width: 150,
                height: 150,
                child: CustomPaint(painter: CompassPainter()),
              ),
              SizedBox(height: 22),
              Text(
                'TripMate AI',
                style: TextStyle(
                  fontFamily: 'Inter',
                  fontSize: 34,
                  fontWeight: FontWeight.w800,
                  color: Colors.white,
                ),
              ),
              SizedBox(height: 10),
              Text(
                'Plan. Travel. Discover.',
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontFamily: 'Inter',
                  fontSize: 22,
                  fontWeight: FontWeight.w600,
                  letterSpacing: 0.5,
                  color: Color(0xff50d9cd),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class CompassPainter extends CustomPainter {
  const CompassPainter();

  @override
  void paint(Canvas canvas, Size size) {
    canvas.save();
    canvas.scale(size.width / 120, size.height / 120);

    const center = Offset(60, 60);

    canvas.drawCircle(
      center,
      49,
      Paint()
        ..color = const Color(0xff304b64)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.5,
    );

    final dotPaint = Paint()..color = const Color(0xff7597a9);

    for (int i = 0; i < 48; i++) {
      final angle = i * 2 * math.pi / 48;

      canvas.drawCircle(
        Offset(60 + 39 * math.cos(angle), 60 + 39 * math.sin(angle)),
        1,
        dotPaint,
      );
    }

    canvas.drawPath(
      Path()
        ..moveTo(84, 21)
        ..lineTo(69, 70)
        ..lineTo(23, 94)
        ..lineTo(47, 46)
        ..close(),
      Paint()..color = const Color(0xff50d9cd),
    );

    canvas.drawPath(
      Path()
        ..moveTo(84, 21)
        ..lineTo(60, 60)
        ..lineTo(23, 94)
        ..lineTo(47, 46)
        ..close(),
      Paint()..color = const Color(0xffe3fffc),
    );

    canvas.drawCircle(center, 5, Paint()..color = const Color(0xff08152a));

    canvas.restore();
  }

  @override
  bool shouldRepaint(covariant CompassPainter oldDelegate) => false;
}

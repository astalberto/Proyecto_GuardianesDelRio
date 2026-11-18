import 'package:flutter/material.dart';

import '../theme/app_colors.dart';

/// Lewy Explorador, la mascota guía (estándar §7.2).
///
/// Es una gota con cara, dibujada en código hasta que exista la ilustración
/// definitiva (decisión D8). Es decorativa: la información nunca depende de
/// ella (§12), así que el lector de pantalla la omite.
class Mascot extends StatelessWidget {
  const Mascot({super.key, this.size = 96, this.onDark = false});

  final double size;

  /// Sobre un panel navy: círculo más oscuro y gota blanca.
  final bool onDark;

  @override
  Widget build(BuildContext context) {
    return ExcludeSemantics(
      child: SizedBox.square(
        dimension: size,
        child: CustomPaint(painter: _MascotPainter(onDark: onDark)),
      ),
    );
  }
}

class _MascotPainter extends CustomPainter {
  const _MascotPainter({required this.onDark});

  final bool onDark;

  @override
  void paint(Canvas canvas, Size size) {
    final s = size.width;
    final body = onDark ? AppColors.onDark : AppColors.navy;
    final face = onDark ? AppColors.navy : AppColors.onDark;

    canvas.drawCircle(
      Offset(s / 2, s / 2),
      s / 2,
      Paint()..color = onDark ? AppColors.onNavySurface : AppColors.tint,
    );

    final cx = s * 0.5;
    final cy = s * 0.59;
    final r = s * 0.22;
    final top = s * 0.17;
    final drop = Path()
      ..moveTo(cx, top)
      ..cubicTo(cx + s * 0.05, top + s * 0.1, cx + r, cy - s * 0.14, cx + r, cy)
      ..arcToPoint(Offset(cx - r, cy), radius: Radius.circular(r))
      ..cubicTo(cx - r, cy - s * 0.14, cx - s * 0.05, top + s * 0.1, cx, top)
      ..close();
    canvas.drawPath(drop, Paint()..color = body);

    final leaf = Path()
      ..moveTo(cx + s * 0.03, top + s * 0.07)
      ..quadraticBezierTo(
        cx + s * 0.09,
        top - s * 0.05,
        cx + s * 0.2,
        top - s * 0.02,
      )
      ..quadraticBezierTo(
        cx + s * 0.18,
        top + s * 0.08,
        cx + s * 0.03,
        top + s * 0.07,
      )
      ..close();
    canvas.drawPath(leaf, Paint()..color = AppColors.lime);

    final eyePaint = Paint()..color = face;
    canvas
      ..drawCircle(Offset(cx - s * 0.08, cy - s * 0.02), s * 0.026, eyePaint)
      ..drawCircle(Offset(cx + s * 0.08, cy - s * 0.02), s * 0.026, eyePaint)
      ..drawArc(
        Rect.fromCircle(center: Offset(cx, cy + s * 0.03), radius: s * 0.07),
        0.35,
        2.44,
        false,
        Paint()
          ..color = face
          ..style = PaintingStyle.stroke
          ..strokeWidth = s * 0.024
          ..strokeCap = StrokeCap.round,
      );
  }

  @override
  bool shouldRepaint(_MascotPainter oldDelegate) =>
      oldDelegate.onDark != onDark;
}

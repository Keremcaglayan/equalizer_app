import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../models/profile.dart';
import '../theme/silver_theme.dart';

/// 10 bandın yumuşak küçük eğri önizlemesi (profil listesi ve detay ekranında).
class BandCurvePreview extends StatelessWidget {
  const BandCurvePreview({
    super.key,
    required this.bands,
    this.width = 62,
    this.height = 32,
    this.active = false,
  });

  final List<double> bands;
  final double width;
  final double height;
  final bool active;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: width,
      height: height,
      padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 3),
      decoration: BoxDecoration(
        color: SilverTheme.railTrough,
        borderRadius: BorderRadius.circular(8),
        border: Border.all(
          color: active
              ? SilverTheme.silverBright.withValues(alpha: 0.6)
              : SilverTheme.silver.withValues(alpha: 0.2),
          width: 0.8,
        ),
      ),
      child: CustomPaint(
        painter: _CurvePainter(bands: bands, active: active),
      ),
    );
  }
}

class _CurvePainter extends CustomPainter {
  _CurvePainter({required this.bands, required this.active});

  final List<double> bands;
  final bool active;

  @override
  void paint(Canvas canvas, Size size) {
    final mid = size.height / 2;
    canvas.drawLine(
      Offset(0, mid),
      Offset(size.width, mid),
      Paint()
        ..color = SilverTheme.silver.withValues(alpha: 0.22)
        ..strokeWidth = 0.7,
    );
    if (bands.isEmpty) return;

    final step = size.width / math.max(1, bands.length - 1);
    final pts = <Offset>[
      for (var i = 0; i < bands.length; i++)
        Offset(
          i * step,
          mid - (bands[i] / Profile.maxBandGain) * (size.height / 2 - 2),
        ),
    ];

    final path = Path()..moveTo(pts.first.dx, pts.first.dy);
    for (var i = 0; i < pts.length - 1; i++) {
      final p0 = i > 0 ? pts[i - 1] : pts[i];
      final p1 = pts[i];
      final p2 = pts[i + 1];
      final p3 = i + 2 < pts.length ? pts[i + 2] : pts[i + 1];
      final cp1x = p1.dx + (p2.dx - p0.dx) / 6;
      final cp1y = (p1.dy + (p2.dy - p0.dy) / 6).clamp(1.0, size.height - 1.0);
      final cp2x = p2.dx - (p3.dx - p1.dx) / 6;
      final cp2y = (p2.dy - (p3.dy - p1.dy) / 6).clamp(1.0, size.height - 1.0);
      path.cubicTo(cp1x, cp1y, cp2x, cp2y, p2.dx, p2.dy);
    }

    final fill = Path.from(path)
      ..lineTo(pts.last.dx, mid)
      ..lineTo(pts.first.dx, mid)
      ..close();
    canvas.drawPath(
      fill,
      Paint()
        ..color = (active ? SilverTheme.platinum : SilverTheme.silver)
            .withValues(alpha: active ? 0.22 : 0.12),
    );

    if (active) {
      canvas.drawPath(
        path,
        Paint()
          ..color = SilverTheme.platinum.withValues(alpha: 0.48)
          ..strokeWidth = 3.5
          ..style = PaintingStyle.stroke
          ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 2.8),
      );
    }

    canvas.drawPath(
      path,
      Paint()
        ..color = active ? SilverTheme.platinum : SilverTheme.silver
        ..strokeWidth = active ? 1.8 : 1.4
        ..style = PaintingStyle.stroke
        ..strokeCap = StrokeCap.round
        ..strokeJoin = StrokeJoin.round,
    );
  }

  @override
  bool shouldRepaint(_CurvePainter old) =>
      old.bands != bands || old.active != active;
}

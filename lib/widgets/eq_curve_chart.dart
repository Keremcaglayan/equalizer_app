import 'package:flutter/material.dart';

import '../models/profile.dart';
import '../theme/silver_theme.dart';

/// 10 bandın anlık frekans tepki eğrisini yumuşak (Catmull-Rom) çizgi,
/// yarı saydam dikey dolgu ve aktifken yumuşak platin parlamayla gösterir.
class EqCurveChart extends StatelessWidget {
  const EqCurveChart({
    super.key,
    required this.bands,
    required this.enabled,
    this.height = 104,
  });

  final List<double> bands;
  final bool enabled;
  final double height;

  @override
  Widget build(BuildContext context) {
    final labelStyle = SilverTheme.tabular(
      Theme.of(context).textTheme.labelSmall?.copyWith(
            fontSize: 8.5,
            color: SilverTheme.steel.withValues(alpha: enabled ? 0.9 : 0.6),
          ),
    );

    return SizedBox(
      height: height,
      width: double.infinity,
      child: Stack(
        children: [
          Positioned.fill(
            child: CustomPaint(
              painter: _EqCurvePainter(bands: bands, enabled: enabled),
            ),
          ),
          IgnorePointer(
            child: Stack(
              children: [
                Positioned(left: 6, top: 2, child: Text('+12', style: labelStyle)),
                Positioned(
                  left: 6,
                  top: height / 2 - 6,
                  child: Text('0 dB', style: labelStyle),
                ),
                Positioned(
                  left: 6,
                  bottom: 2,
                  child: Text('-12', style: labelStyle),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _EqCurvePainter extends CustomPainter {
  _EqCurvePainter({required this.bands, required this.enabled});

  final List<double> bands;
  final bool enabled;

  @override
  void paint(Canvas canvas, Size size) {
    const vPad = 12.0;
    final usableH = size.height - vPad * 2;
    final midY = vPad + usableH / 2;

    // Hafif koyu oyuk grafik arka planı
    final bgRect = Rect.fromLTWH(4, 2, size.width - 8, size.height - 4);
    canvas.drawRRect(
      RRect.fromRectAndRadius(bgRect, const Radius.circular(10)),
      Paint()
        ..shader = const LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [Color(0xFF0A0C10), Color(0xFF10131A), Color(0xFF090B0E)],
        ).createShader(bgRect),
    );
    canvas.drawRRect(
      RRect.fromRectAndRadius(bgRect, const Radius.circular(10)),
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 0.7
        ..color = SilverTheme.silver.withValues(alpha: 0.16),
    );

    // Yatay referans çizgileri (+12, +6, 0, -6, -12 dB)
    final gridPaint = Paint()
      ..color = SilverTheme.silver.withValues(alpha: 0.09)
      ..strokeWidth = 0.75;
    for (final frac in [0.0, 0.25, 0.75, 1.0]) {
      final y = vPad + usableH * frac;
      canvas.drawLine(Offset(6, y), Offset(size.width - 6, y), gridPaint);
    }

    // 0 dB merkez çizgisi (daha belirgin gümüş)
    canvas.drawLine(
      Offset(6, midY),
      Offset(size.width - 6, midY),
      Paint()
        ..shader = const LinearGradient(
          colors: [
            Color(0x18D6DDE7),
            Color(0x5CD6DDE7),
            Color(0x18D6DDE7),
          ],
        ).createShader(Rect.fromLTWH(6, midY, size.width - 12, 1))
        ..strokeWidth = 1.05,
    );

    if (bands.isEmpty) return;

    // Alttaki 10 eşit sütunlu kaydırıcılarla tam hizalı dikey kılavuzlar ve noktalar
    final colW = size.width / bands.length;
    final vGuidePaint = Paint()
      ..color = SilverTheme.silver.withValues(alpha: 0.06)
      ..strokeWidth = 0.7;
    final points = <Offset>[];
    for (var i = 0; i < bands.length; i++) {
      final x = colW * (i + 0.5);
      canvas.drawLine(
        Offset(x, vPad),
        Offset(x, size.height - vPad),
        vGuidePaint,
      );
      final y = midY - (bands[i] / Profile.maxBandGain) * (usableH / 2);
      points.add(Offset(x, y));
    }

    final curve = _buildSmoothPath(points, vPad, size.height - vPad);

    // 0 dB çizgisine kadar yumuşak dikey metalik alan dolgusu
    final fillPath = Path.from(curve)
      ..lineTo(points.last.dx, midY)
      ..lineTo(points.first.dx, midY)
      ..close();
    final fillRect = Rect.fromLTWH(0, vPad, size.width, usableH);
    canvas.drawPath(
      fillPath,
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          stops: const [0.0, 0.5, 1.0],
          colors: enabled
              ? const [
                  Color(0x47F2F5F9),
                  Color(0x0AD6DDE7),
                  Color(0x36AAB4C3),
                ]
              : const [
                  Color(0x1C7B8596),
                  Color(0x047B8596),
                  Color(0x147B8596),
                ],
        ).createShader(fillRect)
        ..style = PaintingStyle.fill,
    );

    // Aktifken çift katmanlı yumuşak platin parlama (glow)
    if (enabled) {
      canvas.drawPath(
        curve,
        Paint()
          ..color = SilverTheme.platinum.withValues(alpha: 0.34)
          ..strokeWidth = 7.0
          ..style = PaintingStyle.stroke
          ..strokeCap = StrokeCap.round
          ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 7.5),
      );
      canvas.drawPath(
        curve,
        Paint()
          ..color = Colors.white.withValues(alpha: 0.52)
          ..strokeWidth = 3.2
          ..style = PaintingStyle.stroke
          ..strokeCap = StrokeCap.round
          ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 2.5),
      );
    }

    // Ana eğri çizgisi
    final linePaint = Paint()
      ..strokeWidth = enabled ? 2.15 : 1.7
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;
    if (enabled) {
      linePaint.shader = const LinearGradient(
        colors: [
          Color(0xFFD0D7E2),
          Color(0xFFFFFFFF),
          Color(0xFFD0D7E2),
        ],
      ).createShader(Rect.fromLTWH(0, 0, size.width, size.height));
    } else {
      linePaint.color = SilverTheme.graphite;
    }
    canvas.drawPath(curve, linePaint);

    // Bant noktaları
    final dotFill = Paint()
      ..color = enabled ? const Color(0xFF0E1117) : const Color(0xFF14171E)
      ..style = PaintingStyle.fill;
    final dotStroke = Paint()
      ..color = enabled ? SilverTheme.platinum : SilverTheme.steel
      ..strokeWidth = enabled ? 1.7 : 1.2
      ..style = PaintingStyle.stroke;
    final dotGlow = Paint()
      ..color = SilverTheme.platinum.withValues(alpha: 0.55)
      ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 4.0);

    for (final p in points) {
      if (enabled) canvas.drawCircle(p, 3.6, dotGlow);
      canvas.drawCircle(p, enabled ? 3.1 : 2.4, dotFill);
      canvas.drawCircle(p, enabled ? 3.1 : 2.4, dotStroke);
    }
  }

  Path _buildSmoothPath(List<Offset> pts, double minY, double maxY) {
    final path = Path()..moveTo(pts.first.dx, pts.first.dy);
    if (pts.length == 1) return path;
    for (var i = 0; i < pts.length - 1; i++) {
      final p0 = i > 0 ? pts[i - 1] : pts[i];
      final p1 = pts[i];
      final p2 = pts[i + 1];
      final p3 = i + 2 < pts.length ? pts[i + 2] : pts[i + 1];

      final cp1x = p1.dx + (p2.dx - p0.dx) / 6;
      final cp1y = (p1.dy + (p2.dy - p0.dy) / 6).clamp(minY, maxY);
      final cp2x = p2.dx - (p3.dx - p1.dx) / 6;
      final cp2y = (p2.dy - (p3.dy - p1.dy) / 6).clamp(minY, maxY);
      path.cubicTo(cp1x, cp1y, cp2x, cp2y, p2.dx, p2.dy);
    }
    return path;
  }

  @override
  bool shouldRepaint(_EqCurvePainter old) {
    if (old.enabled != enabled || old.bands.length != bands.length) return true;
    for (var i = 0; i < bands.length; i++) {
      if (old.bands[i] != bands[i]) return true;
    }
    return false;
  }
}

import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../theme/silver_theme.dart';

/// Fırçalanmış metalik gümüş kaydırıcı topuzu (hi-fi fader knob).
class MetallicSliderThumbShape extends SliderComponentShape {
  const MetallicSliderThumbShape({
    this.radius = 8.5,
    this.dimmed = false,
  });

  final double radius;
  final bool dimmed;

  @override
  Size getPreferredSize(bool isEnabled, bool isDiscrete) =>
      Size.fromRadius(radius);

  @override
  void paint(
    PaintingContext context,
    Offset center, {
    required Animation<double> activationAnimation,
    required Animation<double> enableAnimation,
    required bool isDiscrete,
    required TextPainter labelPainter,
    required RenderBox parentBox,
    required SliderThemeData sliderTheme,
    required TextDirection textDirection,
    required double value,
    required double textScaleFactor,
    required Size sizeWithOverflow,
  }) {
    final canvas = context.canvas;
    final activeFactor = activationAnimation.value;

    // Koyu gölge
    canvas.drawCircle(
      center + const Offset(0, 1.5),
      radius + 0.5,
      Paint()
        ..color = Colors.black.withValues(alpha: 0.65)
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 3.5),
    );

    // Aktif / sürüklerken yumuşak platin parlama
    if (!dimmed) {
      final glowAlpha = 0.22 + activeFactor * 0.36;
      canvas.drawCircle(
        center,
        radius + 2.0 + activeFactor * 2.5,
        Paint()
          ..color = SilverTheme.platinum.withValues(alpha: glowAlpha)
          ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 6),
      );
    }

    // Fırçalanmış metalik gövde
    final rect = Rect.fromCircle(center: center, radius: radius);
    final bodyGradient = dimmed
        ? const LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [Color(0xFF6B7382), Color(0xFF454C59), Color(0xFF2B303A)],
          )
        : const LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            stops: [0.0, 0.45, 1.0],
            colors: [Color(0xFFFFFFFF), Color(0xFFC9D1DE), Color(0xFF6D7686)],
          );
    canvas.drawCircle(
      center,
      radius,
      Paint()..shader = bodyGradient.createShader(rect),
    );

    // İnce gümüş kenar çerçevesi
    canvas.drawCircle(
      center,
      radius - 0.5,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 0.9
        ..color = dimmed
            ? const Color(0x669AA4B4)
            : Colors.white.withValues(alpha: 0.85),
    );

    // Merkezde girintili koyu nokta (milled knob detayı)
    canvas.drawCircle(
      center,
      radius * 0.28,
      Paint()
        ..color = dimmed
            ? const Color(0xFF1D2129)
            : const Color(0xFF141820),
    );
  }
}

/// Oyuk koyu ray, metalik dolgu ve isteğe bağlı merkez (`0 dB`) çentik çizgili
/// özel kaydırıcı yolu.
class MetallicSliderTrackShape extends RoundedRectSliderTrackShape {
  const MetallicSliderTrackShape({
    this.centerZero = false,
    this.dimmed = false,
    this.showCenterTicks = false,
  });

  /// `true` ise dolgu sol uçtan değil tam ortadan (`0 dB` / `Orta`) topuza uzar.
  final bool centerZero;
  final bool dimmed;
  final bool showCenterTicks;

  @override
  void paint(
    PaintingContext context,
    Offset offset, {
    required RenderBox parentBox,
    required SliderThemeData sliderTheme,
    required Animation<double> enableAnimation,
    required TextDirection textDirection,
    required Offset thumbCenter,
    Offset? secondaryOffset,
    bool isDiscrete = false,
    bool isEnabled = false,
    double additionalActiveTrackHeight = 0,
  }) {
    final trackHeight = sliderTheme.trackHeight ?? 4.0;
    final rect = getPreferredRect(
      parentBox: parentBox,
      offset: offset,
      sliderTheme: sliderTheme,
      isEnabled: isEnabled,
      isDiscrete: isDiscrete,
    );
    final canvas = context.canvas;
    final r = Radius.circular(trackHeight / 2);

    // Merkez (0 dB) ve çeyrek çentik işaretleri
    if (showCenterTicks) {
      final midX = rect.center.dx;
      final q1X = rect.left + rect.width * 0.25;
      final q3X = rect.left + rect.width * 0.75;
      final tickPaint = Paint()
        ..color = SilverTheme.silver.withValues(alpha: dimmed ? 0.16 : 0.38)
        ..strokeWidth = 1.0;
      final minorTickPaint = Paint()
        ..color = SilverTheme.silver.withValues(alpha: dimmed ? 0.08 : 0.16)
        ..strokeWidth = 0.8;

      // 0 dB ana çentikleri (rayın iki yanında)
      canvas.drawLine(
        Offset(midX, rect.top - 5.5),
        Offset(midX, rect.top - 1.5),
        tickPaint,
      );
      canvas.drawLine(
        Offset(midX, rect.bottom + 1.5),
        Offset(midX, rect.bottom + 5.5),
        tickPaint,
      );
      for (final x in [q1X, q3X]) {
        canvas.drawLine(
          Offset(x, rect.top - 3.5),
          Offset(x, rect.top - 1.5),
          minorTickPaint,
        );
        canvas.drawLine(
          Offset(x, rect.bottom + 1.5),
          Offset(x, rect.bottom + 3.5),
          minorTickPaint,
        );
      }
    }

    // Oyuk koyu ray (trough)
    final troughRRect = RRect.fromRectAndRadius(rect, r);
    canvas.drawRRect(troughRRect, Paint()..color = SilverTheme.railTrough);
    canvas.drawRRect(
      troughRRect,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 0.75
        ..color = SilverTheme.silver.withValues(alpha: 0.24),
    );

    // Aktif metalik dolgu bölgesi
    final double fillLeft;
    final double fillRight;
    if (centerZero) {
      final midX = rect.center.dx;
      fillLeft = math.min(midX, thumbCenter.dx).clamp(rect.left, rect.right);
      fillRight = math.max(midX, thumbCenter.dx).clamp(rect.left, rect.right);
    } else {
      fillLeft = rect.left;
      fillRight = thumbCenter.dx.clamp(rect.left, rect.right);
    }

    if (fillRight - fillLeft > 0.5) {
      final activeRect = Rect.fromLTRB(fillLeft, rect.top, fillRight, rect.bottom);
      final activeRRect = RRect.fromRectAndRadius(activeRect, r);

      if (!dimmed) {
        canvas.drawRRect(
          activeRRect,
          Paint()
            ..color = SilverTheme.platinum.withValues(alpha: 0.30)
            ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 4),
        );
      }

      final activeGradient = dimmed
          ? const LinearGradient(
              colors: [Color(0xFF474E5C), Color(0xFF5D6575)],
            )
          : const LinearGradient(
              colors: [Color(0xFF9EA8B8), Color(0xFFF2F5F9)],
            );
      canvas.drawRRect(
        activeRRect,
        Paint()..shader = activeGradient.createShader(activeRect),
      );
    }
  }
}

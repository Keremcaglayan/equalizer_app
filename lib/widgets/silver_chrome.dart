import 'package:flutter/material.dart';

import '../theme/silver_theme.dart';

/// Katmanlı obsidyen-grafit arka plan + üstte yumuşak metalik ortam ışıltısı.
class ObsidianBackdrop extends StatelessWidget {
  const ObsidianBackdrop({super.key, required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: const BoxDecoration(gradient: SilverTheme.pageGradient),
      child: Stack(
        fit: StackFit.expand,
        children: [
          const IgnorePointer(
            child: DecoratedBox(
              decoration: BoxDecoration(
                gradient: RadialGradient(
                  center: Alignment(0.0, -1.05),
                  radius: 1.15,
                  colors: [
                    Color(0x1AE6ECF5),
                    Color(0x08B6C0D0),
                    Color(0x00000000),
                  ],
                  stops: [0.0, 0.45, 1.0],
                ),
              ),
            ),
          ),
          child,
        ],
      ),
    );
  }
}

/// Fırçalanmış gümüş kenarlıklı, üst kenar ışık yansımalı koyu metalik kart.
class SilverCard extends StatelessWidget {
  const SilverCard({
    super.key,
    required this.child,
    this.padding,
    this.borderRadius = 16,
    this.highlighted = false,
    this.glow = false,
    this.subtle = false,
    this.danger = false,
    this.onTap,
    this.tapKey,
  });

  final Widget child;
  final EdgeInsetsGeometry? padding;
  final double borderRadius;
  final bool highlighted;
  final bool glow;
  final bool subtle;
  final bool danger;
  final VoidCallback? onTap;
  final Key? tapKey;

  @override
  Widget build(BuildContext context) {
    final radius = BorderRadius.circular(borderRadius);
    final borderGradient = danger
        ? SilverTheme.dangerBorder
        : highlighted
            ? SilverTheme.silverBorderBright
            : subtle
                ? SilverTheme.silverBorderSubtle
                : SilverTheme.silverBorderStandard;

    final surfaceGradient = danger
        ? const LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [Color(0xFF2D171C), Color(0xFF1D0F13)],
          )
        : highlighted
            ? SilverTheme.cardActiveGradient
            : SilverTheme.cardGradient;

    Widget content = padding != null
        ? Padding(padding: padding!, child: child)
        : child;

    if (onTap != null) {
      content = Material(
        type: MaterialType.transparency,
        child: InkWell(
          key: tapKey,
          borderRadius: radius,
          splashColor: SilverTheme.platinum.withValues(alpha: 0.16),
          highlightColor: SilverTheme.silverBright.withValues(alpha: 0.08),
          onTap: onTap,
          child: content,
        ),
      );
    }

    return AnimatedContainer(
      duration: const Duration(milliseconds: 220),
      curve: Curves.easeOut,
      decoration: BoxDecoration(
        borderRadius: radius,
        gradient: surfaceGradient,
        boxShadow: [
          const BoxShadow(
            color: Color(0x8C000000),
            blurRadius: 16,
            offset: Offset(0, 6),
          ),
          if (glow)
            BoxShadow(
              color: SilverTheme.platinum.withValues(alpha: 0.08),
              blurRadius: 20,
              spreadRadius: -2,
            ),
        ],
      ),
      child: CustomPaint(
        foregroundPainter: _MetallicBorderPainter(
          borderRadius: borderRadius,
          strokeWidth: highlighted ? 1.15 : 0.95,
          gradient: borderGradient,
        ),
        child: ClipRRect(
          borderRadius: radius,
          child: Stack(
            children: [
              // Hi-fi panel üst kenar ışık yansıması
              Positioned(
                top: 0,
                left: borderRadius * 0.6,
                right: borderRadius * 0.6,
                height: 1.2,
                child: IgnorePointer(
                  child: DecoratedBox(
                    decoration: BoxDecoration(
                      gradient: danger
                          ? const LinearGradient(
                              colors: [
                                Color(0x00F29CA4),
                                Color(0x55F29CA4),
                                Color(0x00F29CA4),
                              ],
                            )
                          : SilverTheme.topSpecularGradient,
                    ),
                  ),
                ),
              ),
              content,
            ],
          ),
        ),
      ),
    );
  }
}

class _MetallicBorderPainter extends CustomPainter {
  const _MetallicBorderPainter({
    required this.borderRadius,
    required this.strokeWidth,
    required this.gradient,
  });

  final double borderRadius;
  final double strokeWidth;
  final Gradient gradient;

  @override
  void paint(Canvas canvas, Size size) {
    final rect = Offset.zero & size;
    final inset = strokeWidth / 2;
    final rrect = RRect.fromRectAndRadius(
      rect.deflate(inset),
      Radius.circular((borderRadius - inset).clamp(0, double.infinity)),
    );
    final paint = Paint()
      ..shader = gradient.createShader(rect)
      ..strokeWidth = strokeWidth
      ..style = PaintingStyle.stroke;
    canvas.drawRRect(rrect, paint);
  }

  @override
  bool shouldRepaint(_MetallicBorderPainter old) =>
      old.borderRadius != borderRadius ||
      old.strokeWidth != strokeWidth ||
      old.gradient != gradient;
}

/// Dokunulduğunda çapraz gümüş ışık yansıması (shimmer sweep), yumuşak dış
/// parlama (glow) ve hafif basılma tepkisi veren metalik buton.
///
/// İçeride gerçek [FilledButton] veya [OutlinedButton] kullandığı için erişilebilirlik,
/// odaklanma ve mevcut widget testleriyle tam uyumludur.
class SilverShimmerButton extends StatefulWidget {
  const SilverShimmerButton.filled({
    super.key,
    this.buttonKey,
    required this.label,
    required this.onPressed,
    this.icon,
    this.tonal = false,
    this.expand = false,
    this.height = 48,
    this.borderRadius = 14,
    this.padding,
  })  : _isOutlined = false,
        danger = false;

  const SilverShimmerButton.outlined({
    super.key,
    this.buttonKey,
    required this.label,
    required this.onPressed,
    this.icon,
    this.danger = false,
    this.expand = false,
    this.height = 48,
    this.borderRadius = 14,
    this.padding,
  })  : _isOutlined = true,
        tonal = false;

  final Key? buttonKey;
  final IconData? icon;
  final String label;
  final VoidCallback? onPressed;
  final bool _isOutlined;
  final bool tonal;
  final bool danger;
  final bool expand;
  final double height;
  final double borderRadius;
  final EdgeInsetsGeometry? padding;

  @override
  State<SilverShimmerButton> createState() => _SilverShimmerButtonState();
}

class _SilverShimmerButtonState extends State<SilverShimmerButton>
    with SingleTickerProviderStateMixin {
  late final AnimationController _shimmer;
  bool _pressed = false;

  bool get _enabled => widget.onPressed != null;

  @override
  void initState() {
    super.initState();
    _shimmer = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 520),
    );
  }

  @override
  void dispose() {
    _shimmer.dispose();
    super.dispose();
  }

  void _triggerDown() {
    if (!_enabled) return;
    setState(() => _pressed = true);
    _shimmer.forward(from: 0);
  }

  void _triggerUp() {
    if (_pressed) setState(() => _pressed = false);
  }

  @override
  Widget build(BuildContext context) {
    final radius = BorderRadius.circular(widget.borderRadius);
    final isPrimary = !widget._isOutlined && !widget.tonal;

    final Gradient fillGradient;
    final Gradient borderGradient;
    final Color foreground;
    final Color shimmerColor;

    if (!_enabled) {
      fillGradient = const LinearGradient(
        colors: [Color(0xFF15181F), Color(0xFF101319)],
      );
      borderGradient = SilverTheme.silverBorderSubtle;
      foreground = SilverTheme.graphite;
      shimmerColor = Colors.transparent;
    } else if (isPrimary) {
      fillGradient = SilverTheme.primaryButtonGradient;
      borderGradient = SilverTheme.silverBorderBright;
      foreground = const Color(0xFF0A0C10);
      shimmerColor = Colors.white.withValues(alpha: 0.65);
    } else if (widget.tonal) {
      fillGradient = SilverTheme.tonalButtonGradient;
      borderGradient = SilverTheme.silverBorderStandard;
      foreground = SilverTheme.platinum;
      shimmerColor = Colors.white.withValues(alpha: 0.34);
    } else if (widget.danger) {
      fillGradient = const LinearGradient(
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
        colors: [Color(0xFF261418), Color(0xFF170C0F)],
      );
      borderGradient = SilverTheme.dangerBorder;
      foreground = SilverTheme.danger;
      shimmerColor = SilverTheme.danger.withValues(alpha: 0.34);
    } else {
      fillGradient = SilverTheme.outlinedButtonGradient;
      borderGradient = SilverTheme.silverBorderStandard;
      foreground = SilverTheme.silverBright;
      shimmerColor = Colors.white.withValues(alpha: 0.32);
    }

    final effectivePadding = widget.padding ??
        const EdgeInsets.symmetric(horizontal: 18, vertical: 0);

    final baseStyle = ButtonStyle(
      minimumSize: WidgetStatePropertyAll(Size(0, widget.height)),
      padding: WidgetStatePropertyAll(effectivePadding),
      backgroundColor: const WidgetStatePropertyAll(Colors.transparent),
      shadowColor: const WidgetStatePropertyAll(Colors.transparent),
      surfaceTintColor: const WidgetStatePropertyAll(Colors.transparent),
      elevation: const WidgetStatePropertyAll(0),
      foregroundColor: WidgetStatePropertyAll(foreground),
      overlayColor: WidgetStatePropertyAll(
        (isPrimary ? Colors.white : SilverTheme.platinum).withValues(alpha: 0.16),
      ),
      side: const WidgetStatePropertyAll(BorderSide.none),
      shape: WidgetStatePropertyAll(
        RoundedRectangleBorder(borderRadius: radius),
      ),
      textStyle: const WidgetStatePropertyAll(
        TextStyle(
          fontSize: 14,
          fontWeight: FontWeight.w600,
          letterSpacing: 0.25,
        ),
      ),
    );

    final Widget labelWidget = Text(widget.label);
    final Widget iconWidget =
        widget.icon != null ? Icon(widget.icon, size: 19) : const SizedBox.shrink();

    final Widget rawButton;
    if (widget._isOutlined) {
      rawButton = widget.icon != null
          ? OutlinedButton.icon(
              key: widget.buttonKey,
              style: baseStyle,
              onPressed: widget.onPressed,
              icon: iconWidget,
              label: labelWidget,
            )
          : OutlinedButton(
              key: widget.buttonKey,
              style: baseStyle,
              onPressed: widget.onPressed,
              child: labelWidget,
            );
    } else {
      rawButton = widget.icon != null
          ? FilledButton.icon(
              key: widget.buttonKey,
              style: baseStyle,
              onPressed: widget.onPressed,
              icon: iconWidget,
              label: labelWidget,
            )
          : FilledButton(
              key: widget.buttonKey,
              style: baseStyle,
              onPressed: widget.onPressed,
              child: labelWidget,
            );
    }

    final glowColor = widget.danger
        ? SilverTheme.danger
        : SilverTheme.platinum;

    return Listener(
      onPointerDown: (_) => _triggerDown(),
      onPointerUp: (_) => _triggerUp(),
      onPointerCancel: (_) => _triggerUp(),
      child: AnimatedScale(
        scale: _pressed ? 0.98 : 1.0,
        duration: const Duration(milliseconds: 110),
        curve: Curves.easeOut,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 160),
          curve: Curves.easeOut,
          decoration: BoxDecoration(
            borderRadius: radius,
            gradient: fillGradient,
            boxShadow: [
              if (_enabled && _pressed)
                BoxShadow(
                  color: glowColor.withValues(alpha: isPrimary ? 0.42 : 0.28),
                  blurRadius: 18,
                  spreadRadius: -1,
                )
              else if (_enabled && isPrimary)
                BoxShadow(
                  color: SilverTheme.platinum.withValues(alpha: 0.14),
                  blurRadius: 14,
                  offset: const Offset(0, 3),
                ),
            ],
          ),
          child: CustomPaint(
            foregroundPainter: _MetallicBorderPainter(
              borderRadius: widget.borderRadius,
              strokeWidth: _pressed ? 1.4 : 1.05,
              gradient: _pressed && _enabled && !widget.danger
                  ? SilverTheme.silverBorderBright
                  : borderGradient,
            ),
            child: ClipRRect(
              borderRadius: radius,
              child: Stack(
                alignment: Alignment.center,
                children: [
                  Positioned.fill(
                    child: IgnorePointer(
                      child: AnimatedBuilder(
                        animation: _shimmer,
                        builder: (context, _) {
                          final v = _shimmer.value;
                          if (v <= 0.0 || v >= 1.0) {
                            return const SizedBox.shrink();
                          }
                          final slide = -1.6 + v * 3.2;
                          return DecoratedBox(
                            decoration: BoxDecoration(
                              gradient: LinearGradient(
                                begin: Alignment(slide - 0.55, -1.0),
                                end: Alignment(slide + 0.55, 1.0),
                                colors: [
                                  Colors.transparent,
                                  shimmerColor,
                                  Colors.transparent,
                                ],
                                stops: const [0.0, 0.5, 1.0],
                              ),
                            ),
                          );
                        },
                      ),
                    ),
                  ),
                  widget.expand
                      ? SizedBox(width: double.infinity, child: rawButton)
                      : rawButton,
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Hi-fi cihaz LED durum noktası (aktifken platin parlama).
class SilverLedDot extends StatelessWidget {
  const SilverLedDot({
    super.key,
    required this.active,
    this.size = 7,
  });

  final bool active;
  final double size;

  @override
  Widget build(BuildContext context) {
    return AnimatedContainer(
      duration: const Duration(milliseconds: 220),
      width: size,
      height: size,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: active ? SilverTheme.platinum : const Color(0xFF2D333E),
        border: Border.all(
          color: active
              ? Colors.white
              : SilverTheme.steel.withValues(alpha: 0.45),
          width: 0.8,
        ),
        boxShadow: active
            ? [
                BoxShadow(
                  color: SilverTheme.platinum.withValues(alpha: 0.85),
                  blurRadius: 8,
                  spreadRadius: 1,
                ),
              ]
            : null,
      ),
    );
  }
}

/// İnce gümüş kenarlıklı mini durum/değer etiketi.
class SilverPill extends StatelessWidget {
  const SilverPill({
    super.key,
    required this.label,
    this.active = false,
    this.showLed = false,
  });

  final String label;
  final bool active;
  final bool showLed;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(20),
        gradient: active
            ? const LinearGradient(
                colors: [Color(0xFF2D3442), Color(0xFF1B2029)],
              )
            : const LinearGradient(
                colors: [Color(0xFF191D25), Color(0xFF11141A)],
              ),
        border: Border.all(
          color: active
              ? SilverTheme.silverBright.withValues(alpha: 0.72)
              : SilverTheme.silver.withValues(alpha: 0.28),
          width: 0.9,
        ),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (showLed) ...[
            SilverLedDot(active: active, size: 6),
            const SizedBox(width: 6),
          ],
          Text(
            label,
            style: SilverTheme.tabular(
              Theme.of(context).textTheme.labelSmall?.copyWith(
                    color: active ? SilverTheme.platinum : SilverTheme.silver,
                    fontWeight: active ? FontWeight.w600 : FontWeight.w500,
                    letterSpacing: 0.15,
                  ),
            ),
          ),
        ],
      ),
    );
  }
}

/// Yatayda kenarlara doğru sönen ince gümüş ayırıcı çizgi.
class SilverHairline extends StatelessWidget {
  const SilverHairline({
    super.key,
    this.height = 1,
    this.margin = EdgeInsets.zero,
    this.bright = false,
  });

  final double height;
  final EdgeInsetsGeometry margin;
  final bool bright;

  @override
  Widget build(BuildContext context) {
    return Container(
      height: height,
      margin: margin,
      decoration: BoxDecoration(
        gradient: bright
            ? SilverTheme.topSpecularGradient
            : SilverTheme.hairlineDividerGradient,
      ),
    );
  }
}

/// İzli (tracked) büyük harfli bölüm başlığı + sönen gümüş çizgi.
class SilverSectionHeader extends StatelessWidget {
  const SilverSectionHeader({
    super.key,
    required this.title,
    this.padding = const EdgeInsets.fromLTRB(4, 14, 4, 8),
  });

  final String title;
  final EdgeInsetsGeometry padding;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: padding,
      child: Row(
        children: [
          Text(
            title.toUpperCase(),
            style: Theme.of(context).textTheme.labelSmall?.copyWith(
                  color: SilverTheme.silver,
                  fontWeight: FontWeight.w600,
                  letterSpacing: 1.3,
                ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Container(
              height: 0.9,
              decoration: const BoxDecoration(
                gradient: LinearGradient(
                  colors: [Color(0x55D6DDE7), Color(0x00D6DDE7)],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// İkon etrafında dairesel koyu metalik madalyon.
class SilverIconBadge extends StatelessWidget {
  const SilverIconBadge({
    super.key,
    required this.icon,
    this.active = true,
    this.size = 36,
    this.iconSize = 18,
  });

  final IconData icon;
  final bool active;
  final double size;
  final double iconSize;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        gradient: active
            ? const LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: [Color(0xFF2B313E), Color(0xFF141820)],
              )
            : const LinearGradient(
                colors: [Color(0xFF181B22), Color(0xFF0F1117)],
              ),
        border: Border.all(
          color: active
              ? SilverTheme.silverBright.withValues(alpha: 0.55)
              : SilverTheme.graphite.withValues(alpha: 0.45),
          width: 0.9,
        ),
      ),
      child: Icon(
        icon,
        size: iconSize,
        color: active ? SilverTheme.platinum : SilverTheme.steel,
      ),
    );
  }
}

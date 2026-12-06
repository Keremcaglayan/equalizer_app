import 'package:flutter/material.dart';

import '../models/profile.dart';
import '../theme/silver_theme.dart';
import 'metallic_slider_shapes.dart';

/// Tek bir frekans bandı için metalik dikey kaydırıcı.
/// Değer veya frekans etiketine çift dokunulunca [onReset] çağrılır (0 dB).
class BandSlider extends StatelessWidget {
  const BandSlider({
    super.key,
    required this.frequency,
    required this.gain,
    required this.onChanged,
    this.onReset,
    this.enabled = true,
    this.dimmed = false,
  });

  final int frequency;
  final double gain;
  final ValueChanged<double> onChanged;
  final VoidCallback? onReset;
  final bool enabled;
  final bool dimmed;

  static String formatFrequency(int hz) {
    if (hz >= 1000) {
      final k = hz / 1000;
      return '${k == k.roundToDouble() ? k.toInt() : k}k';
    }
    return '$hz';
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isNonZero = gain.abs() > 0.05;
    final gainText = '${gain > 0 ? '+' : ''}${gain.toStringAsFixed(0)}';

    return Column(
      children: [
        GestureDetector(
          behavior: HitTestBehavior.opaque,
          onDoubleTap: enabled ? onReset : null,
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: 4, horizontal: 1),
            child: Text(
              gainText,
              maxLines: 1,
              style: SilverTheme.tabular(
                theme.textTheme.labelSmall?.copyWith(
                  fontSize: 10.5,
                  color: isNonZero && !dimmed
                      ? SilverTheme.platinum
                      : SilverTheme.steel,
                  fontWeight: isNonZero ? FontWeight.w600 : FontWeight.normal,
                ),
              ),
            ),
          ),
        ),
        Expanded(
          child: RotatedBox(
            quarterTurns: 3,
            child: SliderTheme(
              data: SliderTheme.of(context).copyWith(
                trackHeight: 4.0,
                trackShape: MetallicSliderTrackShape(
                  centerZero: true,
                  dimmed: dimmed,
                  showCenterTicks: true,
                ),
                thumbShape: MetallicSliderThumbShape(
                  radius: 7.5,
                  dimmed: dimmed,
                ),
                overlayColor: SilverTheme.platinum.withValues(alpha: 0.14),
                overlayShape:
                    const RoundSliderOverlayShape(overlayRadius: 14),
                tickMarkShape: SliderTickMarkShape.noTickMark,
              ),
              child: Slider(
                value: gain,
                min: Profile.minBandGain,
                max: Profile.maxBandGain,
                divisions: 48,
                onChanged: enabled ? onChanged : null,
              ),
            ),
          ),
        ),
        GestureDetector(
          behavior: HitTestBehavior.opaque,
          onDoubleTap: enabled ? onReset : null,
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: 4, horizontal: 1),
            child: Text(
              formatFrequency(frequency),
              maxLines: 1,
              style: SilverTheme.tabular(
                theme.textTheme.labelSmall?.copyWith(
                  fontSize: 10,
                  color: SilverTheme.steel,
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }
}

import 'package:flutter/material.dart';

import '../theme/silver_theme.dart';
import 'metallic_slider_shapes.dart';
import 'silver_chrome.dart';

/// Metalik ikon madalyonu + başlık + sabit genişlikli (tabular) değer etiketi +
/// fırçalanmış gümüş yatay kaydırıcı.
/// Üst satıra çift dokunulunca [onReset] çağrılır.
class LabeledSlider extends StatelessWidget {
  const LabeledSlider({
    super.key,
    required this.icon,
    required this.label,
    required this.valueText,
    required this.value,
    required this.min,
    required this.max,
    required this.onChanged,
    this.onReset,
    this.valueKey,
    this.divisions,
    this.minLabel,
    this.maxLabel,
    this.centerZero = false,
    this.enabled = true,
    this.dimmed = false,
  });

  final IconData icon;
  final String label;
  final String valueText;
  final double value;
  final double min;
  final double max;
  final int? divisions;
  final ValueChanged<double> onChanged;
  final VoidCallback? onReset;
  final Key? valueKey;
  final String? minLabel;
  final String? maxLabel;
  final bool centerZero;
  final bool enabled;
  final bool dimmed;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isNonZero = centerZero ? value.abs() > 0.01 : value > min;
    final small = theme.textTheme.labelSmall?.copyWith(
      color: SilverTheme.steel,
      fontSize: 10.5,
    );

    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          GestureDetector(
            key: valueKey,
            behavior: HitTestBehavior.opaque,
            onDoubleTap: enabled ? onReset : null,
            child: Padding(
              padding: const EdgeInsets.symmetric(vertical: 2),
              child: Row(
                children: [
                  SilverIconBadge(
                    icon: icon,
                    active: !dimmed && isNonZero,
                    size: 30,
                    iconSize: 15,
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      label,
                      style: theme.textTheme.titleSmall?.copyWith(
                        color: dimmed
                            ? SilverTheme.silver
                            : SilverTheme.platinum,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                  ),
                  Container(
                    padding:
                        const EdgeInsets.symmetric(horizontal: 9, vertical: 3),
                    decoration: BoxDecoration(
                      color: SilverTheme.railTrough,
                      borderRadius: BorderRadius.circular(8),
                      border: Border.all(
                        color: isNonZero && !dimmed
                            ? SilverTheme.silverBright.withValues(alpha: 0.55)
                            : SilverTheme.silver.withValues(alpha: 0.2),
                        width: 0.8,
                      ),
                    ),
                    child: Text(
                      valueText,
                      style: SilverTheme.tabular(
                        theme.textTheme.labelMedium?.copyWith(
                          color: isNonZero && !dimmed
                              ? SilverTheme.platinum
                              : SilverTheme.silver,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
          Row(
            children: [
              if (minLabel != null) ...[
                Text(minLabel!, style: small),
                const SizedBox(width: 4),
              ],
              Expanded(
                child: SliderTheme(
                  data: SliderTheme.of(context).copyWith(
                    trackHeight: 4.5,
                    trackShape: MetallicSliderTrackShape(
                      centerZero: centerZero,
                      dimmed: dimmed,
                      showCenterTicks: centerZero,
                    ),
                    thumbShape: MetallicSliderThumbShape(
                      radius: 8.5,
                      dimmed: dimmed,
                    ),
                    overlayColor: SilverTheme.platinum.withValues(alpha: 0.14),
                    overlayShape:
                        const RoundSliderOverlayShape(overlayRadius: 16),
                    tickMarkShape: SliderTickMarkShape.noTickMark,
                  ),
                  child: Slider(
                    value: value,
                    min: min,
                    max: max,
                    divisions: divisions,
                    onChanged: enabled ? onChanged : null,
                  ),
                ),
              ),
              if (maxLabel != null) ...[
                const SizedBox(width: 4),
                Text(maxLabel!, style: small),
              ],
            ],
          ),
        ],
      ),
    );
  }
}

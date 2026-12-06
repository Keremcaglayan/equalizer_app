import 'package:flutter/material.dart';

import '../models/profile.dart';
import '../state/app_scope.dart';
import '../theme/silver_theme.dart';
import '../widgets/band_slider.dart';
import '../widgets/eq_curve_chart.dart';
import '../widgets/labeled_slider.dart';
import '../widgets/silver_chrome.dart';
import 'devices_screen.dart';
import 'profile_detail_screen.dart';

/// Ana Ekolayzer ekranı (SPEC §3, K1, K4, K5).
class EqualizerScreen extends StatelessWidget {
  const EqualizerScreen({super.key});

  static String balanceText(double b) {
    if (b.abs() < 0.01) return 'Orta';
    final pct = (b.abs() * 100).round();
    return b < 0 ? 'Sol %$pct' : 'Sağ %$pct';
  }

  static String dbText(double v) =>
      '${v > 0 ? '+' : ''}${v.toStringAsFixed(1)} dB';

  @override
  Widget build(BuildContext context) {
    final c = AppScope.of(context);
    final s = c.current;
    final theme = Theme.of(context);
    final dimmed = !c.isEqEnabled;
    final activeDevice = c.activeDeviceRule;
    final deviceLabel = activeDevice?.deviceName ??
        (c.isUsingRealDevices ? 'Cihaz algılanmadı' : 'Örnek cihaz modu');
    final deviceIcon = activeDevice != null
        ? DevicesScreen.iconFor(activeDevice, c.deviceKind(activeDevice.deviceId))
        : Icons.headphones_outlined;

    return Scaffold(
      backgroundColor: Colors.transparent,
      appBar: AppBar(
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text('Ekolayzer'),
            const SizedBox(height: 1),
            Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                SilverLedDot(active: c.isEqEnabled, size: 6),
                const SizedBox(width: 6),
                Flexible(
                  child: Text(
                    c.activeTitle,
                    key: const Key('activeProfileTitle'),
                    overflow: TextOverflow.ellipsis,
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: c.isEqEnabled
                          ? SilverTheme.silverBright
                          : SilverTheme.steel,
                      letterSpacing: 0.15,
                    ),
                  ),
                ),
              ],
            ),
          ],
        ),
        actions: [
          Text(
            c.isEqEnabled ? 'Açık' : 'Kapalı',
            style: theme.textTheme.labelMedium?.copyWith(
              color: c.isEqEnabled ? SilverTheme.platinum : SilverTheme.steel,
              fontWeight: c.isEqEnabled ? FontWeight.w600 : FontWeight.w400,
            ),
          ),
          const SizedBox(width: 4),
          Switch(
            key: const Key('eqMasterSwitch'),
            value: c.isEqEnabled,
            onChanged: c.setEqEnabled,
          ),
          const SizedBox(width: 8),
        ],
        bottom: const PreferredSize(
          preferredSize: Size.fromHeight(1),
          child: SilverHairline(),
        ),
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(12, 12, 12, 24),
        children: [
          SilverCard(
            tapKey: const Key('connectedDeviceBanner'),
            borderRadius: 14,
            highlighted: activeDevice != null && c.isEqEnabled,
            subtle: activeDevice == null,
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 9),
            onTap: () => AppScope.tabs(context).value = AppScope.tabDevices,
            child: Row(
              children: [
                SilverIconBadge(
                  icon: deviceIcon,
                  active: activeDevice != null,
                  size: 32,
                  iconSize: 16,
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Row(
                    children: [
                      Text(
                        'Çıkış: ',
                        style: theme.textTheme.bodySmall
                            ?.copyWith(color: SilverTheme.steel),
                      ),
                      Flexible(
                        child: Text(
                          deviceLabel,
                          key: const Key('connectedDeviceName'),
                          overflow: TextOverflow.ellipsis,
                          style: theme.textTheme.labelLarge?.copyWith(
                            color: activeDevice != null
                                ? SilverTheme.platinum
                                : SilverTheme.silver,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                if (activeDevice != null) ...[
                  const SilverLedDot(active: true, size: 6),
                  const SizedBox(width: 8),
                ],
                const Icon(
                  Icons.chevron_right,
                  size: 18,
                  color: SilverTheme.steel,
                ),
              ],
            ),
          ),
          const SizedBox(height: 10),
          if (c.isEqEnabled && c.audioStatus.message != null)
            Padding(
              padding: const EdgeInsets.only(bottom: 10),
              child: SilverCard(
                borderRadius: 14,
                danger: c.audioStatus.isUnavailable,
                padding: const EdgeInsets.all(12),
                child: Row(
                  children: [
                    Icon(
                      c.audioStatus.isUnavailable
                          ? Icons.warning_amber_rounded
                          : Icons.info_outline,
                      size: 19,
                      color: c.audioStatus.isUnavailable
                          ? SilverTheme.danger
                          : SilverTheme.silverBright,
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Text(
                        c.audioStatus.message!,
                        style: theme.textTheme.bodySmall?.copyWith(
                          color: c.audioStatus.isUnavailable
                              ? const Color(0xFFFFC9CE)
                              : SilverTheme.silverBright,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          AnimatedOpacity(
            duration: const Duration(milliseconds: 220),
            opacity: dimmed ? 0.62 : 1.0,
            child: SilverCard(
              highlighted: c.isEqEnabled,
              glow: c.isEqEnabled,
              subtle: dimmed,
              padding: const EdgeInsets.fromLTRB(6, 10, 6, 10),
              child: Column(
                children: [
                  EqCurveChart(
                    key: const Key('eqCurveChart'),
                    bands: s.bands,
                    enabled: c.isEqEnabled,
                  ),
                  const SilverHairline(
                    margin: EdgeInsets.symmetric(vertical: 8, horizontal: 6),
                  ),
                  SizedBox(
                    height: 226,
                    child: Row(
                      children: [
                        for (var i = 0; i < Profile.bandCount; i++)
                          Expanded(
                            child: BandSlider(
                              key: Key('band_$i'),
                              frequency: Profile.bandFrequencies[i],
                              gain: s.bands[i],
                              dimmed: dimmed,
                              onChanged: (v) => c.setBand(i, v),
                              onReset: () => c.setBand(i, 0.0),
                            ),
                          ),
                      ],
                    ),
                  ),
                  Padding(
                    padding: const EdgeInsets.only(top: 4),
                    child: Text(
                      'Sıfırlamak için değerlere çift dokunun',
                      style: theme.textTheme.labelSmall?.copyWith(
                        fontSize: 10.5,
                        color: SilverTheme.steel.withValues(alpha: 0.8),
                        letterSpacing: 0.15,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 10),
          AnimatedOpacity(
            duration: const Duration(milliseconds: 220),
            opacity: dimmed ? 0.62 : 1.0,
            child: SilverCard(
              subtle: dimmed,
              padding: const EdgeInsets.fromLTRB(14, 8, 14, 8),
              child: Column(
                children: [
                  LabeledSlider(
                    valueKey: const Key('bassHeader'),
                    icon: Icons.speaker,
                    label: 'Bas Güçlendirme',
                    valueText: '%${s.bassBoost}',
                    value: s.bassBoost.toDouble(),
                    min: 0,
                    max: 100,
                    divisions: 100,
                    dimmed: dimmed,
                    onChanged: (v) => c.setBassBoost(v.round()),
                    onReset: () => c.setBassBoost(0),
                  ),
                  const SilverHairline(margin: EdgeInsets.symmetric(vertical: 2)),
                  LabeledSlider(
                    valueKey: const Key('virtualizerHeader'),
                    icon: Icons.surround_sound,
                    label: 'Sanallaştırıcı',
                    valueText: '%${s.virtualizer}',
                    value: s.virtualizer.toDouble(),
                    min: 0,
                    max: 100,
                    divisions: 100,
                    dimmed: dimmed,
                    onChanged: (v) => c.setVirtualizer(v.round()),
                    onReset: () => c.setVirtualizer(0),
                  ),
                  const SilverHairline(margin: EdgeInsets.symmetric(vertical: 2)),
                  LabeledSlider(
                    valueKey: const Key('preampHeader'),
                    icon: Icons.volume_up,
                    label: 'Ön Yükseltici (Preamp)',
                    valueText: dbText(s.preamp),
                    value: s.preamp,
                    min: Profile.minPreamp,
                    max: Profile.maxPreamp,
                    divisions: 48,
                    centerZero: true,
                    dimmed: dimmed,
                    onChanged: c.setPreamp,
                    onReset: () => c.setPreamp(0.0),
                  ),
                  const SilverHairline(margin: EdgeInsets.symmetric(vertical: 2)),
                  LabeledSlider(
                    valueKey: const Key('balanceHeader'),
                    icon: Icons.balance,
                    label: 'Kanal Dengesi',
                    valueText: balanceText(s.balance),
                    value: s.balance,
                    min: -1,
                    max: 1,
                    divisions: 40,
                    minLabel: 'Sol',
                    maxLabel: 'Sağ',
                    centerZero: true,
                    dimmed: dimmed,
                    onChanged: c.setBalance,
                    onReset: () => c.setBalance(0.0),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 16),
          Row(
            children: [
              SilverShimmerButton.outlined(
                buttonKey: const Key('resetButton'),
                icon: Icons.restart_alt,
                label: 'Sıfırla',
                onPressed: c.isFlat ? null : c.resetToFlat,
              ),
              const SizedBox(width: 12),
              Expanded(
                child: SilverShimmerButton.filled(
                  buttonKey: const Key('saveButton'),
                  expand: true,
                  icon: Icons.save,
                  label: 'Kaydet',
                  onPressed: c.canSaveAsNewProfile
                      ? () {
                          Navigator.of(context).push(MaterialPageRoute(
                            builder: (_) =>
                                ProfileDetailScreen.draft(settings: c.current),
                          ));
                        }
                      : null,
                ),
              ),
            ],
          ),
          if (c.isUnmodifiedPreset)
            Padding(
              padding: const EdgeInsets.only(top: 8),
              child: Text(
                'Hazır profil zaten kayıtlı; yeni profil olarak kaydetmek için '
                'bir ayarı değiştirin.',
                textAlign: TextAlign.center,
                style: theme.textTheme.labelSmall
                    ?.copyWith(color: SilverTheme.steel),
              ),
            ),
        ],
      ),
    );
  }
}

import 'package:flutter/material.dart';

import '../models/device_rule.dart';
import '../models/profile.dart';
import '../state/app_scope.dart';
import '../theme/silver_theme.dart';
import '../widgets/silver_chrome.dart';

/// Cihazlar ve Ayarlar ekranı (SPEC §3, Senaryo 7–8, K3, K7).
class DevicesScreen extends StatelessWidget {
  const DevicesScreen({super.key});

  static IconData iconFor(DeviceRule rule, String? kind) {
    if (kind == 'bluetooth') return Icons.bluetooth_audio;
    if (kind == 'usb') return Icons.usb;
    if (kind == 'speaker') return Icons.speaker_phone;
    if (kind == 'wired') return Icons.headphones;
    final id = rule.deviceId.toLowerCase();
    if (id.contains('car')) return Icons.directions_car;
    if (id.contains('builtin_speaker')) return Icons.speaker_phone;
    if (id.contains('speaker')) return Icons.speaker;
    if (id.contains('usb')) return Icons.usb;
    if (id.startsWith('bt_') || id.contains('bluetooth')) {
      return Icons.bluetooth_audio;
    }
    return Icons.headphones;
  }

  @override
  Widget build(BuildContext context) {
    final c = AppScope.of(context);
    final theme = Theme.of(context);
    final profiles = c.allProfiles;
    final connectedIds = c.connectedDeviceIds;

    return Scaffold(
      backgroundColor: Colors.transparent,
      appBar: AppBar(
        title: const Text('Cihazlar ve Ayarlar'),
        actions: [
          if (c.isUsingRealDevices)
            IconButton(
              key: const Key('refreshDevicesButton'),
              tooltip: 'Cihazları yenile',
              icon: const Icon(Icons.refresh),
              onPressed: c.refreshDevices,
            ),
        ],
        bottom: const PreferredSize(
          preferredSize: Size.fromHeight(1),
          child: SilverHairline(),
        ),
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(12, 4, 12, 24),
        children: [
          const SilverSectionHeader(title: 'Ses Cihazları'),
          if (!c.isUsingRealDevices &&
              c.deviceRules.any((r) => r.deviceId.startsWith('sample_')))
            Padding(
              padding: const EdgeInsets.fromLTRB(4, 0, 4, 10),
              child: Text(
                'Bu platformda gerçek cihaz algılama desteklenmiyor; '
                'aşağıdakiler örnek cihazlardır.',
                style: theme.textTheme.bodySmall
                    ?.copyWith(color: SilverTheme.steel),
              ),
            ),
          if (c.isUsingRealDevices && c.needsBluetoothPermission)
            Padding(
              padding: const EdgeInsets.only(bottom: 10),
              child: SilverCard(
                borderRadius: 14,
                padding: const EdgeInsets.fromLTRB(12, 10, 10, 10),
                child: Row(
                  children: [
                    const SilverIconBadge(
                      icon: Icons.bluetooth,
                      size: 34,
                      iconSize: 17,
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Text(
                        'Şu an bağlı olmayan eşleştirilmiş Bluetooth '
                        'cihazlarını da listelemek için izin verin.',
                        style: theme.textTheme.bodySmall?.copyWith(
                          color: SilverTheme.silverBright,
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    SilverShimmerButton.outlined(
                      buttonKey: const Key('btPermissionButton'),
                      height: 36,
                      borderRadius: 12,
                      padding: const EdgeInsets.symmetric(horizontal: 12),
                      onPressed: c.requestBluetoothPermission,
                      label: 'İzin Ver',
                    ),
                  ],
                ),
              ),
            ),
          if (c.deviceRules.isEmpty)
            SilverCard(
              subtle: true,
              borderRadius: 14,
              padding: const EdgeInsets.all(14),
              child: Text(
                'Henüz kayıtlı ses cihazı yok. Bir kulaklık veya Bluetooth '
                'hoparlör bağladığınızda burada görünecektir.',
                style: theme.textTheme.bodySmall
                    ?.copyWith(color: SilverTheme.steel),
              ),
            ),
          for (final rule in c.deviceRules)
            Padding(
              padding: const EdgeInsets.only(bottom: 10),
              child: _DeviceCard(
                rule: rule,
                kind: c.deviceKind(rule.deviceId),
                isConnected: connectedIds.contains(rule.deviceId),
                isLastActive: c.appState.lastActiveDeviceId == rule.deviceId,
                selectedProfileId: c.profileById(rule.assignedProfileId)?.id,
                profiles: profiles,
                onProfileChanged: (id) => c.setDeviceProfile(rule.deviceId, id),
                onAutoSwitchChanged: (v) =>
                    c.setDeviceAutoSwitch(rule.deviceId, v),
              ),
            ),
          const SilverSectionHeader(title: 'Genel'),
          SilverCard(
            highlighted: c.appState.keepAliveInBackground,
            padding: const EdgeInsets.symmetric(vertical: 4),
            child: SwitchListTile(
              key: const Key('keepAliveSwitch'),
              secondary: SilverIconBadge(
                icon: Icons.all_inclusive,
                active: c.appState.keepAliveInBackground,
              ),
              title: const Text(
                'Arka planda kesintisiz çalış',
                style: TextStyle(
                  color: SilverTheme.platinum,
                  fontWeight: FontWeight.w500,
                ),
              ),
              subtitle: const Text(
                'Uygulama arka plandayken veya ekran kilitliyken ekolayzer '
                'ön plan servisiyle etkin kalır.',
                style: TextStyle(color: SilverTheme.steel),
              ),
              value: c.appState.keepAliveInBackground,
              onChanged: c.setKeepAliveInBackground,
            ),
          ),
        ],
      ),
    );
  }
}

class _DeviceCard extends StatelessWidget {
  const _DeviceCard({
    required this.rule,
    required this.kind,
    required this.isConnected,
    required this.isLastActive,
    required this.selectedProfileId,
    required this.profiles,
    required this.onProfileChanged,
    required this.onAutoSwitchChanged,
  });

  final DeviceRule rule;
  final String? kind;
  final bool isConnected;
  final bool isLastActive;
  final String? selectedProfileId;
  final List<Profile> profiles;
  final ValueChanged<String?> onProfileChanged;
  final ValueChanged<bool> onAutoSwitchChanged;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return SilverCard(
      key: Key('device_${rule.deviceId}'),
      highlighted: isConnected,
      glow: isConnected,
      subtle: !isConnected,
      padding: const EdgeInsets.fromLTRB(14, 12, 14, 6),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              SilverIconBadge(
                icon: DevicesScreen.iconFor(rule, kind),
                active: isConnected,
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Text(
                  rule.deviceName,
                  style: theme.textTheme.titleMedium?.copyWith(
                    color: isConnected
                        ? SilverTheme.platinum
                        : SilverTheme.silverBright,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
              if (isConnected)
                const SilverPill(label: 'Bağlı', active: true, showLed: true)
              else if (isLastActive)
                const SilverPill(label: 'Son bağlanan'),
            ],
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              Text(
                'Profil:',
                style: theme.textTheme.bodySmall
                    ?.copyWith(color: SilverTheme.silver),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 12),
                  decoration: BoxDecoration(
                    color: SilverTheme.railTrough,
                    borderRadius: BorderRadius.circular(10),
                    border: Border.all(
                      color: SilverTheme.silver.withValues(alpha: 0.34),
                      width: 0.9,
                    ),
                  ),
                  child: DropdownButtonHideUnderline(
                    child: DropdownButton<String?>(
                      key: Key('deviceProfile_${rule.deviceId}'),
                      isExpanded: true,
                      dropdownColor: SilverTheme.surfaceDialog,
                      iconEnabledColor: SilverTheme.silverBright,
                      value: selectedProfileId,
                      hint: const Text(
                        'Profil atanmadı',
                        style: TextStyle(color: SilverTheme.steel),
                      ),
                      items: [
                        const DropdownMenuItem<String?>(
                          value: null,
                          child: Text(
                            'Profil atanmadı',
                            style: TextStyle(color: SilverTheme.steel),
                          ),
                        ),
                        for (final p in profiles)
                          DropdownMenuItem<String?>(
                            value: p.id,
                            child: Text(
                              p.name,
                              style:
                                  const TextStyle(color: SilverTheme.platinum),
                            ),
                          ),
                      ],
                      onChanged: onProfileChanged,
                    ),
                  ),
                ),
              ),
            ],
          ),
          const SilverHairline(margin: EdgeInsets.only(top: 10)),
          SwitchListTile(
            key: Key('deviceAuto_${rule.deviceId}'),
            contentPadding: EdgeInsets.zero,
            title: const Text(
              'Bağlanınca otomatik uygula',
              style: TextStyle(color: SilverTheme.silverBright, fontSize: 14),
            ),
            value: rule.autoSwitch,
            onChanged: onAutoSwitchChanged,
          ),
        ],
      ),
    );
  }
}

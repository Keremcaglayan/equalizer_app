import 'dart:async';

import 'package:flutter/services.dart';

import '../models/profile.dart';

/// Yerel Android ses motorunun anlık yetenek ve durum özeti.
class AudioEngineStatus {
  const AudioEngineStatus({
    this.backend = 'idle',
    this.hardwareBandCount = 0,
    this.supportsPreamp = true,
    this.supportsBalance = true,
    this.supportsBassBoost = true,
    this.supportsVirtualizer = true,
    this.serviceRunning = false,
    this.message,
  });

  /// `'idle'`, `'dynamics_processing'`, `'legacy_equalizer'` veya `'unavailable'`.
  final String backend;
  final int hardwareBandCount;
  final bool supportsPreamp;
  final bool supportsBalance;
  final bool supportsBassBoost;
  final bool supportsVirtualizer;
  final bool serviceRunning;
  final String? message;

  bool get isUnavailable => backend == 'unavailable';
  bool get isLegacy => backend == 'legacy_equalizer';

  factory AudioEngineStatus.fromMap(Map<Object?, Object?>? map) {
    if (map == null) return const AudioEngineStatus();
    return AudioEngineStatus(
      backend: (map['backend'] as String?) ?? 'idle',
      hardwareBandCount: ((map['hardwareBandCount'] as num?) ?? 0).toInt(),
      supportsPreamp: (map['supportsPreamp'] as bool?) ?? false,
      supportsBalance: (map['supportsBalance'] as bool?) ?? false,
      supportsBassBoost: (map['supportsBassBoost'] as bool?) ?? false,
      supportsVirtualizer: (map['supportsVirtualizer'] as bool?) ?? false,
      serviceRunning: (map['serviceRunning'] as bool?) ?? false,
      message: map['message'] as String?,
    );
  }
}

/// İşletim sisteminden gelen geçici ses çıkış cihazı bilgisi.
/// (`DeviceRule` modeline SPEC §5 dışı alan eklenmez.)
class DetectedAudioDevice {
  const DetectedAudioDevice({
    required this.deviceId,
    required this.deviceName,
    required this.kind,
    required this.isConnected,
  });

  final String deviceId;
  final String deviceName;

  /// `'bluetooth'`, `'wired'`, `'usb'`, `'speaker'` veya `'other'`.
  final String kind;
  final bool isConnected;

  factory DetectedAudioDevice.fromMap(Map<Object?, Object?> map) {
    return DetectedAudioDevice(
      deviceId: map['deviceId'] as String,
      deviceName: map['deviceName'] as String,
      kind: (map['kind'] as String?) ?? 'other',
      isConnected: (map['isConnected'] as bool?) ?? false,
    );
  }
}

/// Anlık ses cihazları listesi ve bağlantı değişim olayı.
class AudioDevicesSnapshot {
  const AudioDevicesSnapshot({
    this.devices = const [],
    this.activeDeviceId,
    this.connectedDeviceId,
    this.needsBluetoothPermission = false,
  });

  final List<DetectedAudioDevice> devices;
  final String? activeDeviceId;

  /// Yeni bağlanan cihaz varsa (otomatik profil geçişini tetikler).
  final String? connectedDeviceId;
  final bool needsBluetoothPermission;

  factory AudioDevicesSnapshot.fromMap(Map<Object?, Object?>? map) {
    if (map == null) return const AudioDevicesSnapshot();
    final rawList = (map['devices'] as List<Object?>?) ?? const [];
    final devices = <DetectedAudioDevice>[];
    for (final item in rawList) {
      if (item is Map<Object?, Object?>) {
        devices.add(DetectedAudioDevice.fromMap(item));
      }
    }
    return AudioDevicesSnapshot(
      devices: devices,
      activeDeviceId: map['activeDeviceId'] as String?,
      connectedDeviceId: map['connectedDeviceId'] as String?,
      needsBluetoothPermission:
          (map['needsBluetoothPermission'] as bool?) ?? false,
    );
  }
}

/// Arka plan servisi tarafından uygulanmış bekleyen profil/cihaz senkronizasyonu.
class PendingBackgroundSync {
  const PendingBackgroundSync({this.profileId, this.deviceId});

  final String? profileId;
  final String? deviceId;
}

/// Platform ses ve cihaz köprüsü arayüzü.
abstract class AudioBridge {
  bool get isSupported;

  Stream<AudioDevicesSnapshot> get deviceEvents;

  Future<AudioEngineStatus> applyState({
    required bool enabled,
    required Profile settings,
    required String profileName,
    required bool keepAliveInBackground,
  });

  Future<AudioEngineStatus> setEnabled({
    required bool enabled,
    required String profileName,
    required bool keepAliveInBackground,
  });

  Future<void> setBand(int index, double gainDb);
  Future<void> setBassBoost(int strengthPct);
  Future<void> setVirtualizer(int strengthPct);
  Future<void> setPreampAndBalance(double preampDb, double balance);

  Future<bool> setKeepAlive({
    required bool keepAlive,
    required bool enabled,
    required String profileName,
  });

  Future<AudioEngineStatus> getStatus();
  Future<PendingBackgroundSync> consumePendingSync();
  Future<AudioDevicesSnapshot> getAudioDevices();
  Future<bool> requestBluetoothPermission();

  /// Arka planda Activity kapalıyken cihaz bağlanırsa servisin doğrudan
  /// uygulayabilmesi için otomatik geçiş kurallarını gönderir.
  Future<void> syncAutoSwitchRules(Map<String, Profile> rulesByDeviceId);
}

/// Android yerel `MethodChannel` / `EventChannel` uygulaması (SPEC §6).
class MethodChannelAudioService implements AudioBridge {
  static const MethodChannel _method =
      MethodChannel('com.example.equalizer_app/audio');
  static const EventChannel _events =
      EventChannel('com.example.equalizer_app/devices');

  Stream<AudioDevicesSnapshot>? _cachedStream;

  @override
  bool get isSupported => true;

  @override
  Stream<AudioDevicesSnapshot> get deviceEvents {
    _cachedStream ??= _events.receiveBroadcastStream().map((event) {
      if (event is Map<Object?, Object?>) {
        return AudioDevicesSnapshot.fromMap(event);
      }
      return const AudioDevicesSnapshot();
    }).handleError((_) {});
    return _cachedStream!;
  }

  @override
  Future<AudioEngineStatus> applyState({
    required bool enabled,
    required Profile settings,
    required String profileName,
    required bool keepAliveInBackground,
  }) async {
    return _guardStatus(() async {
      final res = await _method.invokeMethod<Map<Object?, Object?>>(
        'applyState',
        {
          'enabled': enabled,
          'bands': settings.bands,
          'bassBoost': settings.bassBoost,
          'virtualizer': settings.virtualizer,
          'preamp': settings.preamp,
          'balance': settings.balance,
          'profileName': profileName,
          'keepAliveInBackground': keepAliveInBackground,
        },
      );
      return AudioEngineStatus.fromMap(res);
    });
  }

  @override
  Future<AudioEngineStatus> setEnabled({
    required bool enabled,
    required String profileName,
    required bool keepAliveInBackground,
  }) async {
    return _guardStatus(() async {
      final res = await _method.invokeMethod<Map<Object?, Object?>>(
        'setEnabled',
        {
          'enabled': enabled,
          'profileName': profileName,
          'keepAliveInBackground': keepAliveInBackground,
        },
      );
      return AudioEngineStatus.fromMap(res);
    });
  }

  @override
  Future<void> setBand(int index, double gainDb) => _guardVoid(
        () => _method.invokeMethod<void>(
          'setBand',
          {'index': index, 'gain': gainDb},
        ),
      );

  @override
  Future<void> setBassBoost(int strengthPct) => _guardVoid(
        () => _method.invokeMethod<void>(
          'setBassBoost',
          {'strength': strengthPct},
        ),
      );

  @override
  Future<void> setVirtualizer(int strengthPct) => _guardVoid(
        () => _method.invokeMethod<void>(
          'setVirtualizer',
          {'strength': strengthPct},
        ),
      );

  @override
  Future<void> setPreampAndBalance(double preampDb, double balance) =>
      _guardVoid(
        () => _method.invokeMethod<void>(
          'setPreampAndBalance',
          {'preamp': preampDb, 'balance': balance},
        ),
      );

  @override
  Future<bool> setKeepAlive({
    required bool keepAlive,
    required bool enabled,
    required String profileName,
  }) async {
    try {
      final running = await _method.invokeMethod<bool>('setKeepAlive', {
        'keepAlive': keepAlive,
        'enabled': enabled,
        'profileName': profileName,
      });
      return running ?? false;
    } on PlatformException {
      return false;
    } on MissingPluginException {
      return false;
    }
  }

  @override
  Future<AudioEngineStatus> getStatus() => _guardStatus(() async {
        final res =
            await _method.invokeMethod<Map<Object?, Object?>>('getStatus');
        return AudioEngineStatus.fromMap(res);
      });

  @override
  Future<PendingBackgroundSync> consumePendingSync() async {
    try {
      final res = await _method
          .invokeMethod<Map<Object?, Object?>>('consumePendingSync');
      if (res == null) return const PendingBackgroundSync();
      return PendingBackgroundSync(
        profileId: res['profileId'] as String?,
        deviceId: res['deviceId'] as String?,
      );
    } on PlatformException {
      return const PendingBackgroundSync();
    } on MissingPluginException {
      return const PendingBackgroundSync();
    }
  }

  @override
  Future<AudioDevicesSnapshot> getAudioDevices() async {
    try {
      final res = await _method
          .invokeMethod<Map<Object?, Object?>>('getAudioDevices');
      return AudioDevicesSnapshot.fromMap(res);
    } on PlatformException {
      return const AudioDevicesSnapshot();
    } on MissingPluginException {
      return const AudioDevicesSnapshot();
    }
  }

  @override
  Future<bool> requestBluetoothPermission() async {
    try {
      return (await _method.invokeMethod<bool>('requestBluetoothPermission')) ??
          false;
    } on PlatformException {
      return false;
    } on MissingPluginException {
      return false;
    }
  }

  @override
  Future<void> syncAutoSwitchRules(Map<String, Profile> rulesByDeviceId) {
    final payload = <String, Map<String, Object>>{};
    for (final entry in rulesByDeviceId.entries) {
      final p = entry.value;
      payload[entry.key] = {
        'profileId': p.id,
        'profileName': p.name,
        'bands': p.bands,
        'bassBoost': p.bassBoost,
        'virtualizer': p.virtualizer,
        'preamp': p.preamp,
        'balance': p.balance,
      };
    }
    return _guardVoid(
      () => _method.invokeMethod<void>('syncAutoSwitchRules', {
        'rules': payload,
      }),
    );
  }

  Future<AudioEngineStatus> _guardStatus(
    Future<AudioEngineStatus> Function() action,
  ) async {
    try {
      return await action();
    } on PlatformException catch (e) {
      return AudioEngineStatus(
        backend: 'unavailable',
        supportsPreamp: false,
        supportsBalance: false,
        supportsBassBoost: false,
        supportsVirtualizer: false,
        message: 'Ses motoru hatası: ${e.message ?? e.code}',
      );
    } on MissingPluginException {
      return const AudioEngineStatus();
    }
  }

  Future<void> _guardVoid(Future<void> Function() action) async {
    try {
      await action();
    } on PlatformException {
      // Hızlı kaydırıcı hareketlerinde arayüzü engelleme.
    } on MissingPluginException {
      // Desteklenmeyen platform / test ortamı.
    }
  }
}

/// Android dışındaki platformlar ve birim testleri için boş köprü.
class NoopAudioService implements AudioBridge {
  const NoopAudioService();

  @override
  bool get isSupported => false;

  @override
  Stream<AudioDevicesSnapshot> get deviceEvents => const Stream.empty();

  @override
  Future<AudioEngineStatus> applyState({
    required bool enabled,
    required Profile settings,
    required String profileName,
    required bool keepAliveInBackground,
  }) async =>
      const AudioEngineStatus();

  @override
  Future<AudioEngineStatus> setEnabled({
    required bool enabled,
    required String profileName,
    required bool keepAliveInBackground,
  }) async =>
      const AudioEngineStatus();

  @override
  Future<void> setBand(int index, double gainDb) async {}

  @override
  Future<void> setBassBoost(int strengthPct) async {}

  @override
  Future<void> setVirtualizer(int strengthPct) async {}

  @override
  Future<void> setPreampAndBalance(double preampDb, double balance) async {}

  @override
  Future<bool> setKeepAlive({
    required bool keepAlive,
    required bool enabled,
    required String profileName,
  }) async =>
      false;

  @override
  Future<AudioEngineStatus> getStatus() async => const AudioEngineStatus();

  @override
  Future<PendingBackgroundSync> consumePendingSync() async =>
      const PendingBackgroundSync();

  @override
  Future<AudioDevicesSnapshot> getAudioDevices() async =>
      const AudioDevicesSnapshot();

  @override
  Future<bool> requestBluetoothPermission() async => false;

  @override
  Future<void> syncAutoSwitchRules(Map<String, Profile> rulesByDeviceId) async {}
}

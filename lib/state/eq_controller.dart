import 'dart:async';

import 'package:flutter/foundation.dart';

import '../data/presets.dart';
import '../models/app_state.dart';
import '../models/device_rule.dart';
import '../models/profile.dart';
import '../services/audio_service.dart';
import '../services/storage_service.dart';

/// Uygulamanın tek durum kaynağı (Flutter'ın yerleşik `ChangeNotifier`'ı;
/// SPEC §6'da olmayan ek durum yönetimi paketi kullanılmaz).
class EqController extends ChangeNotifier {
  EqController(this._storage, {AudioBridge? audio})
      : _audio = audio ?? const NoopAudioService();

  static const String _currentId = 'current';

  final StorageService _storage;
  final AudioBridge _audio;

  List<Profile> _customProfiles = [];
  List<DeviceRule> _deviceRules = [];
  AppState _appState = const AppState();
  Profile _current = Profile.flat(id: _currentId);

  AudioEngineStatus _audioStatus = const AudioEngineStatus();
  Set<String> _connectedDeviceIds = {};
  Map<String, String> _deviceKinds = {};
  String? _activeDeviceId;
  bool _needsBluetoothPermission = false;
  bool _platformInitialized = false;

  Timer? _saveTimer;
  StreamSubscription<AudioDevicesSnapshot>? _deviceSub;

  // ---------------------------------------------------------------- Getters

  AppState get appState => _appState;
  bool get isEqEnabled => _appState.isEqEnabled;
  AudioEngineStatus get audioStatus => _audioStatus;
  bool get isUsingRealDevices => _audio.isSupported;
  Set<String> get connectedDeviceIds => Set.unmodifiable(_connectedDeviceIds);
  String? get activeDeviceId => _activeDeviceId;
  bool get needsBluetoothPermission => _needsBluetoothPermission;

  /// Ana ekranda gösterilecek şu an bağlı öncelikli ses cihazı.
  DeviceRule? get activeDeviceRule {
    final targetId = _activeDeviceId ??
        (_connectedDeviceIds.isNotEmpty ? _connectedDeviceIds.first : null);
    if (targetId == null) return null;
    for (final r in _deviceRules) {
      if (r.deviceId == targetId) return r;
    }
    return null;
  }

  String? get activeDeviceName => activeDeviceRule?.deviceName;

  String? deviceKind(String deviceId) => _deviceKinds[deviceId];

  /// Ana Ekolayzer ekranındaki anlık ayarlar.
  Profile get current => _current;

  List<Profile> get presetProfiles => Presets.all;
  List<Profile> get customProfiles => List.unmodifiable(_customProfiles);
  List<Profile> get allProfiles => [...Presets.all, ..._customProfiles];
  List<DeviceRule> get deviceRules => List.unmodifiable(_deviceRules);

  Profile? profileById(String? id) {
    if (id == null) return null;
    for (final p in allProfiles) {
      if (p.id == id) return p;
    }
    return null;
  }

  Profile? get activeProfile => profileById(_appState.activeProfileId);

  /// Aktif profil, kullanıcı kaydırıcılarla oynadıktan sonra değişti mi?
  bool get isModified {
    final active = activeProfile;
    if (active == null) return false;
    return !_sameSettings(active, _current);
  }

  /// Tüm bantlar 0 dB ve tüm efektler nötr mü?
  bool get isFlat {
    if (_current.bassBoost != 0 ||
        _current.virtualizer != 0 ||
        _current.preamp.abs() > 0.05 ||
        _current.balance.abs() > 0.01) {
      return false;
    }
    for (final g in _current.bands) {
      if (g.abs() > 0.05) return false;
    }
    return true;
  }

  /// Aktif profil bir hazır profilse ve hiçbir kaydırıcı değiştirilmediyse true.
  bool get isUnmodifiedPreset =>
      (activeProfile?.isPreset ?? false) && !isModified;

  /// Ana ekrandaki "Kaydet" butonu etkin mi?
  bool get canSaveAsNewProfile => !isUnmodifiedPreset;

  /// Ana ekrandaki "aktif profil başlığı" (SPEC §3).
  String get activeTitle {
    final active = activeProfile;
    if (active == null) return 'Özel Ayar';
    return isModified ? '${active.name} (değiştirildi)' : active.name;
  }

  // ------------------------------------------------------------ Yükleme

  void load() {
    _customProfiles = _storage.loadCustomProfiles();
    _deviceRules = _storage.loadDeviceRules();
    if (_audio.isSupported) {
      // Gerçek Android cihaz algılaması etkinken Aşama A örneklerini temizle.
      final hadSamples =
          _deviceRules.any((r) => r.deviceId.startsWith('sample_'));
      if (hadSamples) {
        _deviceRules = _deviceRules
            .where((r) => !r.deviceId.startsWith('sample_'))
            .toList();
        _storage.saveDeviceRules(_deviceRules);
      }
    } else if (_deviceRules.isEmpty) {
      _deviceRules = _sampleDevices();
    }
    // Soğuk açılışta ekolayzer kapalı başlar; son kaydırıcı değerleri (K1)
    // korunur. Arka plan servisi zaten çalışıyorsa `initPlatform` içinde açık
    // olarak devam ettirilir (K7).
    _appState = _storage.loadAppState().copyWith(isEqEnabled: false);
    if (profileById(_appState.activeProfileId) == null) {
      _appState = _appState.copyWith(clearActiveProfile: true);
    }
    _current = (_storage.loadCurrentSettings() ??
            activeProfile ??
            Profile.flat(id: _currentId))
        .copyWith(id: _currentId, isPreset: false);
    notifyListeners();
  }

  /// Yerel Android ses motorunu, cihaz dinleyicisini ve ön plan servisini
  /// senkronize eder.
  Future<void> initPlatform() async {
    if (!_audio.isSupported || _platformInitialized) return;
    _platformInitialized = true;

    await _applyPendingBackgroundSync();

    // K7: Ön plan servisi zaten çalışıyorsa (bildirimden/arka plandan dönüş)
    // ekolayzeri kesmeden açık durumda tut; soğuk başlangıçta kapalı bırak.
    final existingStatus = await _audio.getStatus();
    if (existingStatus.serviceRunning) {
      _appState = _appState.copyWith(isEqEnabled: true);
      _audioStatus = existingStatus;
    } else {
      _appState = _appState.copyWith(isEqEnabled: false);
      _audioStatus = await _audio.applyState(
        enabled: false,
        settings: _current,
        profileName: activeTitle,
        keepAliveInBackground: _appState.keepAliveInBackground,
      );
    }
    await _storage.saveAppState(_appState);

    final snapshot = await _audio.getAudioDevices();
    _mergeDevicesSnapshot(snapshot, triggerAutoSwitch: false);

    _deviceSub = _audio.deviceEvents.listen((event) {
      _mergeDevicesSnapshot(event, triggerAutoSwitch: true);
    });

    await _syncAutoSwitchRules();
    notifyListeners();
  }

  /// Uygulama arka plandan öne geldiğinde bekleyen değişimleri ve cihazları
  /// yeniler.
  Future<void> onAppResumed() async {
    if (!_audio.isSupported) return;
    await _applyPendingBackgroundSync();
    await refreshDevices();
    _audioStatus = await _audio.getStatus();
    notifyListeners();
  }

  Future<void> refreshDevices() async {
    if (!_audio.isSupported) return;
    final snapshot = await _audio.getAudioDevices();
    _mergeDevicesSnapshot(snapshot, triggerAutoSwitch: false);
  }

  Future<bool> requestBluetoothPermission() async {
    if (!_audio.isSupported) return false;
    final granted = await _audio.requestBluetoothPermission();
    await refreshDevices();
    return granted;
  }

  // ------------------------------------------------ Ana Ekolayzer ayarları

  void setEqEnabled(bool value) {
    _appState = _appState.copyWith(isEqEnabled: value);
    _storage.saveAppState(_appState);
    notifyListeners();
    if (_audio.isSupported) {
      unawaited(
        _audio
            .applyState(
              enabled: value,
              settings: _current,
              profileName: activeTitle,
              keepAliveInBackground: _appState.keepAliveInBackground,
            )
            .then(_updateAudioStatus),
      );
    }
  }

  void setBand(int index, double gain) {
    final clamped = gain.clamp(Profile.minBandGain, Profile.maxBandGain);
    final bands = [..._current.bands];
    bands[index] = clamped;
    _updateCurrent(_current.copyWith(bands: bands));
    if (_audio.isSupported) {
      unawaited(_audio.setBand(index, clamped));
    }
  }

  void setBassBoost(int value) {
    final clamped = value.clamp(0, 100);
    _updateCurrent(_current.copyWith(bassBoost: clamped));
    if (_audio.isSupported) {
      unawaited(_audio.setBassBoost(clamped));
    }
  }

  void setVirtualizer(int value) {
    final clamped = value.clamp(0, 100);
    _updateCurrent(_current.copyWith(virtualizer: clamped));
    if (_audio.isSupported) {
      unawaited(_audio.setVirtualizer(clamped));
    }
  }

  void setPreamp(double value) {
    final clamped = value.clamp(Profile.minPreamp, Profile.maxPreamp);
    _updateCurrent(_current.copyWith(preamp: clamped));
    if (_audio.isSupported) {
      unawaited(_audio.setPreampAndBalance(clamped, _current.balance));
    }
  }

  void setBalance(double value) {
    final clamped = value.clamp(-1.0, 1.0);
    _updateCurrent(_current.copyWith(balance: clamped));
    if (_audio.isSupported) {
      unawaited(_audio.setPreampAndBalance(_current.preamp, clamped));
    }
  }

  /// Tüm bantları (0 dB) ve efektleri (Bas %0, Sanal %0, Preamp 0 dB, Denge Orta)
  /// sıfırlar.
  void resetToFlat() {
    _saveTimer?.cancel();
    _current = Profile.flat(id: _currentId);
    _appState = _appState.copyWith(clearActiveProfile: true);
    _storage.saveAppState(_appState);
    _storage.saveCurrentSettings(_current);
    notifyListeners();
    if (_audio.isSupported) {
      unawaited(
        _audio
            .applyState(
              enabled: _appState.isEqEnabled,
              settings: _current,
              profileName: activeTitle,
              keepAliveInBackground: _appState.keepAliveInBackground,
            )
            .then(_updateAudioStatus),
      );
    }
  }

  // ------------------------------------------------------------ Profiller

  /// Profili Ana Ekolayzer'a uygular (SPEC §3, K2).
  void applyProfile(String profileId) {
    final profile = profileById(profileId);
    if (profile == null) return;
    // Anlık ayarlar hiçbir zaman "hazır profil" değildir.
    _current = profile.copyWith(id: _currentId, isPreset: false);
    _appState = _appState.copyWith(activeProfileId: profile.id);
    _storage.saveAppState(_appState);
    _storage.saveCurrentSettings(_current);
    notifyListeners();
    if (_audio.isSupported) {
      unawaited(
        _audio
            .applyState(
              enabled: _appState.isEqEnabled,
              settings: _current,
              profileName: activeTitle,
              keepAliveInBackground: _appState.keepAliveInBackground,
            )
            .then(_updateAudioStatus),
      );
    }
  }

  /// Verilen ayarları yeni bir özel profil olarak kaydeder (Senaryo 2).
  Profile createProfile(String name, Profile settings) {
    final profile = settings.copyWith(
      id: _newId(),
      name: name.trim(),
      isPreset: false,
      createdAt: DateTime.now(),
    );
    _customProfiles = [..._customProfiles, profile];
    _storage.saveCustomProfiles(_customProfiles);
    if (_sameSettings(profile, _current)) {
      _appState = _appState.copyWith(activeProfileId: profile.id);
      _storage.saveAppState(_appState);
      if (_audio.isSupported && _appState.isEqEnabled) {
        unawaited(_audio.setKeepAlive(
          keepAlive: _appState.keepAliveInBackground,
          enabled: _appState.isEqEnabled,
          profileName: activeTitle,
        ));
      }
    }
    notifyListeners();
    return profile;
  }

  void renameProfile(String profileId, String newName) {
    _customProfiles = [
      for (final p in _customProfiles)
        p.id == profileId ? p.copyWith(name: newName.trim()) : p,
    ];
    _storage.saveCustomProfiles(_customProfiles);
    notifyListeners();
    if (_audio.isSupported) {
      unawaited(_syncAutoSwitchRules());
      if (_appState.activeProfileId == profileId && _appState.isEqEnabled) {
        unawaited(_audio.setKeepAlive(
          keepAlive: _appState.keepAliveInBackground,
          enabled: _appState.isEqEnabled,
          profileName: activeTitle,
        ));
      }
    }
  }

  void deleteProfile(String profileId) {
    _customProfiles =
        _customProfiles.where((p) => p.id != profileId).toList();
    _storage.saveCustomProfiles(_customProfiles);
    if (_appState.activeProfileId == profileId) {
      _appState = _appState.copyWith(clearActiveProfile: true);
      _storage.saveAppState(_appState);
    }
    if (_deviceRules.any((r) => r.assignedProfileId == profileId)) {
      _deviceRules = [
        for (final r in _deviceRules)
          r.assignedProfileId == profileId
              ? r.copyWith(clearAssignedProfile: true)
              : r,
      ];
      _storage.saveDeviceRules(_deviceRules);
    }
    notifyListeners();
    if (_audio.isSupported) {
      unawaited(_syncAutoSwitchRules());
    }
  }

  /// İçe aktarılan profili yeni bir özel profil olarak ekler (Senaryo 6, K6).
  Profile importProfile(Profile imported) {
    var name = imported.name.trim().isEmpty ? 'İçe Aktarılan' : imported.name;
    final names = allProfiles.map((p) => p.name).toSet();
    if (names.contains(name)) {
      var i = 2;
      while (names.contains('$name ($i)')) {
        i++;
      }
      name = '$name ($i)';
    }
    final profile = imported.copyWith(
      id: _newId(),
      name: name,
      isPreset: false,
      createdAt: DateTime.now(),
    );
    _customProfiles = [..._customProfiles, profile];
    _storage.saveCustomProfiles(_customProfiles);
    notifyListeners();
    return profile;
  }

  // ------------------------------------------------ Cihazlar ve Ayarlar

  void setDeviceProfile(String deviceId, String? profileId) {
    _updateRule(
      deviceId,
      (r) => profileId == null
          ? r.copyWith(clearAssignedProfile: true)
          : r.copyWith(assignedProfileId: profileId),
    );
  }

  void setDeviceAutoSwitch(String deviceId, bool value) {
    _updateRule(deviceId, (r) => r.copyWith(autoSwitch: value));
  }

  void setKeepAliveInBackground(bool value) {
    _appState = _appState.copyWith(keepAliveInBackground: value);
    _storage.saveAppState(_appState);
    notifyListeners();
    if (_audio.isSupported) {
      unawaited(
        _audio
            .setKeepAlive(
              keepAlive: value,
              enabled: _appState.isEqEnabled,
              profileName: activeTitle,
            )
            .then((running) {
              _audioStatus = AudioEngineStatus(
                backend: _audioStatus.backend,
                hardwareBandCount: _audioStatus.hardwareBandCount,
                supportsPreamp: _audioStatus.supportsPreamp,
                supportsBalance: _audioStatus.supportsBalance,
                supportsBassBoost: _audioStatus.supportsBassBoost,
                supportsVirtualizer: _audioStatus.supportsVirtualizer,
                serviceRunning: running,
                message: _audioStatus.message,
              );
              notifyListeners();
            }),
      );
    }
  }

  /// Bir ses cihazı bağlandığında çağrılır (SPEC §2.1-3, K3).
  void onDeviceConnected(String deviceId) {
    _appState = _appState.copyWith(lastActiveDeviceId: deviceId);
    _storage.saveAppState(_appState);
    for (final rule in _deviceRules) {
      if (rule.deviceId == deviceId &&
          rule.autoSwitch &&
          rule.assignedProfileId != null) {
        applyProfile(rule.assignedProfileId!);
        return;
      }
    }
    notifyListeners();
  }

  // ------------------------------------------------------------ Yardımcılar

  Future<void> _applyPendingBackgroundSync() async {
    final pending = await _audio.consumePendingSync();
    var changed = false;
    if (pending.deviceId != null) {
      _appState = _appState.copyWith(lastActiveDeviceId: pending.deviceId);
      changed = true;
    }
    if (pending.profileId != null) {
      final profile = profileById(pending.profileId);
      if (profile != null) {
        _current = profile.copyWith(id: _currentId, isPreset: false);
        _appState = _appState.copyWith(activeProfileId: profile.id);
        _storage.saveCurrentSettings(_current);
        changed = true;
      }
    }
    if (changed) {
      _storage.saveAppState(_appState);
    }
  }

  void _mergeDevicesSnapshot(
    AudioDevicesSnapshot snapshot, {
    required bool triggerAutoSwitch,
  }) {
    _needsBluetoothPermission = snapshot.needsBluetoothPermission;
    _activeDeviceId = snapshot.activeDeviceId;
    _connectedDeviceIds = {
      for (final d in snapshot.devices)
        if (d.isConnected) d.deviceId,
    };
    final kinds = Map<String, String>.from(_deviceKinds);
    for (final d in snapshot.devices) {
      kinds[d.deviceId] = d.kind;
    }
    _deviceKinds = kinds;

    final existingById = {
      for (final r in _deviceRules)
        if (!r.deviceId.startsWith('sample_')) r.deviceId: r,
    };
    final merged = <DeviceRule>[];
    final seen = <String>{};
    var rulesChanged = false;

    for (final detected in snapshot.devices) {
      seen.add(detected.deviceId);
      final prev = existingById[detected.deviceId];
      if (prev == null) {
        merged.add(DeviceRule(
          deviceId: detected.deviceId,
          deviceName: detected.deviceName,
        ));
        rulesChanged = true;
      } else if (prev.deviceName != detected.deviceName) {
        merged.add(prev.copyWith(deviceName: detected.deviceName));
        rulesChanged = true;
      } else {
        merged.add(prev);
      }
    }

    // Daha önce profil atanmış / kaydedilmiş ama şu an listede olmayan cihazları koru
    for (final prev in existingById.values) {
      if (!seen.contains(prev.deviceId)) {
        merged.add(prev);
      }
    }

    if (rulesChanged || merged.length != _deviceRules.length) {
      _deviceRules = merged;
      _storage.saveDeviceRules(_deviceRules);
    } else {
      _deviceRules = merged;
    }

    if (triggerAutoSwitch && snapshot.connectedDeviceId != null) {
      onDeviceConnected(snapshot.connectedDeviceId!);
    } else {
      notifyListeners();
    }
  }

  Future<void> _syncAutoSwitchRules() {
    final map = <String, Profile>{};
    for (final r in _deviceRules) {
      if (r.autoSwitch && r.assignedProfileId != null) {
        final p = profileById(r.assignedProfileId);
        if (p != null) map[r.deviceId] = p;
      }
    }
    return _audio.syncAutoSwitchRules(map);
  }

  void _updateAudioStatus(AudioEngineStatus status) {
    _audioStatus = status;
    notifyListeners();
  }

  void _updateCurrent(Profile updated) {
    _current = updated;
    notifyListeners();
    _saveTimer?.cancel();
    _saveTimer = Timer(const Duration(milliseconds: 400), () {
      _storage.saveCurrentSettings(_current);
    });
  }

  void _updateRule(String deviceId, DeviceRule Function(DeviceRule) change) {
    _deviceRules = [
      for (final r in _deviceRules) r.deviceId == deviceId ? change(r) : r,
    ];
    _storage.saveDeviceRules(_deviceRules);
    notifyListeners();
    if (_audio.isSupported) {
      unawaited(_syncAutoSwitchRules());
    }
  }

  static bool _sameSettings(Profile a, Profile b) {
    if (a.bassBoost != b.bassBoost ||
        a.virtualizer != b.virtualizer ||
        a.preamp != b.preamp ||
        a.balance != b.balance) {
      return false;
    }
    for (var i = 0; i < Profile.bandCount; i++) {
      if ((a.bands[i] - b.bands[i]).abs() > 0.05) return false;
    }
    return true;
  }

  static String _newId() => 'user_${DateTime.now().microsecondsSinceEpoch}';

  /// Android dışı ortamlar ve birim testleri için örnek cihazlar.
  static List<DeviceRule> _sampleDevices() => const [
        DeviceRule(deviceId: 'sample_wired', deviceName: 'Kablolu Kulaklık'),
        DeviceRule(
            deviceId: 'sample_bt_speaker', deviceName: 'Bluetooth Hoparlör'),
        DeviceRule(deviceId: 'sample_car', deviceName: 'Araç Ses Sistemi'),
      ];

  @override
  void dispose() {
    _deviceSub?.cancel();
    if (_saveTimer?.isActive ?? false) {
      _saveTimer!.cancel();
      _storage.saveCurrentSettings(_current);
    }
    super.dispose();
  }
}

import 'dart:async';
import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:equalizer_app/main.dart';
import 'package:equalizer_app/models/app_state.dart';
import 'package:equalizer_app/models/profile.dart';
import 'package:equalizer_app/services/audio_service.dart';
import 'package:equalizer_app/services/profile_codec.dart';
import 'package:equalizer_app/services/storage_service.dart';
import 'package:equalizer_app/state/eq_controller.dart';

class _FakeAudioBridge implements AudioBridge {
  final StreamController<AudioDevicesSnapshot> events =
      StreamController<AudioDevicesSnapshot>.broadcast();

  AudioEngineStatus nextStatus = const AudioEngineStatus(
    backend: 'dynamics_processing',
    hardwareBandCount: 10,
    supportsPreamp: true,
    supportsBalance: true,
    supportsBassBoost: true,
    supportsVirtualizer: true,
    serviceRunning: false,
  );
  AudioDevicesSnapshot initialDevices = const AudioDevicesSnapshot();
  PendingBackgroundSync pendingSync = const PendingBackgroundSync();

  bool? lastEnabled;
  Profile? lastApplied;
  final Map<int, double> bandCalls = {};
  int? lastBass;
  int? lastVirtualizer;
  double? lastPreamp;
  double? lastBalance;
  bool? lastKeepAlive;
  Map<String, Profile> syncedRules = {};

  @override
  bool get isSupported => true;

  @override
  Stream<AudioDevicesSnapshot> get deviceEvents => events.stream;

  @override
  Future<AudioEngineStatus> applyState({
    required bool enabled,
    required Profile settings,
    required String profileName,
    required bool keepAliveInBackground,
  }) async {
    lastEnabled = enabled;
    lastApplied = settings;
    lastKeepAlive = keepAliveInBackground;
    return AudioEngineStatus(
      backend: nextStatus.backend,
      hardwareBandCount: nextStatus.hardwareBandCount,
      supportsPreamp: nextStatus.supportsPreamp,
      supportsBalance: nextStatus.supportsBalance,
      supportsBassBoost: nextStatus.supportsBassBoost,
      supportsVirtualizer: nextStatus.supportsVirtualizer,
      serviceRunning: enabled && keepAliveInBackground,
      message: nextStatus.message,
    );
  }

  @override
  Future<AudioEngineStatus> setEnabled({
    required bool enabled,
    required String profileName,
    required bool keepAliveInBackground,
  }) async {
    lastEnabled = enabled;
    return nextStatus;
  }

  @override
  Future<void> setBand(int index, double gainDb) async {
    bandCalls[index] = gainDb;
  }

  @override
  Future<void> setBassBoost(int strengthPct) async {
    lastBass = strengthPct;
  }

  @override
  Future<void> setVirtualizer(int strengthPct) async {
    lastVirtualizer = strengthPct;
  }

  @override
  Future<void> setPreampAndBalance(double preampDb, double balance) async {
    lastPreamp = preampDb;
    lastBalance = balance;
  }

  @override
  Future<bool> setKeepAlive({
    required bool keepAlive,
    required bool enabled,
    required String profileName,
  }) async {
    lastKeepAlive = keepAlive;
    return enabled && keepAlive;
  }

  @override
  Future<AudioEngineStatus> getStatus() async => nextStatus;

  @override
  Future<PendingBackgroundSync> consumePendingSync() async {
    final p = pendingSync;
    pendingSync = const PendingBackgroundSync();
    return p;
  }

  @override
  Future<AudioDevicesSnapshot> getAudioDevices() async => initialDevices;

  @override
  Future<bool> requestBluetoothPermission() async => true;

  @override
  Future<void> syncAutoSwitchRules(Map<String, Profile> rulesByDeviceId) async {
    syncedRules = Map.of(rulesByDeviceId);
  }

  Future<void> close() => events.close();
}

Future<EqController> _controller({
  AudioBridge? audio,
  Map<String, Object> initialPrefs = const {},
}) async {
  SharedPreferences.setMockInitialValues(initialPrefs);
  final storage = await StorageService.create();
  return EqController(storage, audio: audio)..load();
}

void _setPhoneViewport(WidgetTester tester) {
  tester.view.physicalSize = const Size(1080, 2600);
  tester.view.devicePixelRatio = 2.5;
  addTearDown(tester.view.reset);
}

void main() {
  testWidgets('Ana ekran 10 bant, canlı eğri, bağlı cihaz ve alt menü ile açılır',
      (tester) async {
    final c = await _controller();
    await tester.pumpWidget(EqualizerApp(controller: c));

    expect(find.byKey(const Key('eqCurveChart')), findsOneWidget);
    expect(find.byKey(const Key('connectedDeviceBanner')), findsOneWidget);
    for (var i = 0; i < Profile.bandCount; i++) {
      expect(find.byKey(Key('band_$i')), findsOneWidget);
    }
    expect(find.text('Profiller'), findsWidgets);
    expect(find.text('Cihazlar'), findsOneWidget);
  });

  testWidgets('Bağlı cihaz adı ana ekranda görünür ve dokununca Cihazlar sekmesine gider',
      (tester) async {
    final fake = _FakeAudioBridge()
      ..initialDevices = const AudioDevicesSnapshot(
        devices: [
          DetectedAudioDevice(
            deviceId: 'bt_11:22',
            deviceName: 'Galaxy Buds',
            kind: 'bluetooth',
            isConnected: true,
          ),
        ],
        activeDeviceId: 'bt_11:22',
      );
    addTearDown(fake.close);
    final c = await _controller(audio: fake);
    await c.initPlatform();

    await tester.pumpWidget(EqualizerApp(controller: c));
    expect(find.text('Galaxy Buds'), findsWidgets);

    await tester.tap(find.byKey(const Key('connectedDeviceBanner')));
    await tester.pumpAndSettle();
    expect(find.text('Cihazlar ve Ayarlar'), findsOneWidget);
  });

  test('Soğuk açılışta EQ kapalı başlar ama son kaydırıcı değerleri (K1) korunur',
      () async {
    final savedProfile = Profile.flat(id: 'current').copyWith(
      bands: [6, 8, 0, 0, 0, 0, 0, 0, 0, 10],
      bassBoost: 55,
    );
    final fake = _FakeAudioBridge();
    addTearDown(fake.close);

    final c = await _controller(
      audio: fake,
      initialPrefs: {
        'app_state': jsonEncode(
          const AppState(isEqEnabled: true, keepAliveInBackground: true).toJson(),
        ),
        'current_settings': jsonEncode(savedProfile.toJson()),
      },
    );
    await c.initPlatform();

    expect(c.isEqEnabled, isFalse);
    expect(fake.lastEnabled, isFalse);
    expect(c.current.bands[1], 8);
    expect(c.current.bands[9], 10);
    expect(c.current.bassBoost, 55);
  });

  test('K7: ön plan servisi zaten çalışıyorsa yeniden açılışta EQ açık kalır',
      () async {
    final fake = _FakeAudioBridge()
      ..nextStatus = const AudioEngineStatus(
        backend: 'dynamics_processing',
        hardwareBandCount: 10,
        serviceRunning: true,
      );
    addTearDown(fake.close);

    final c = await _controller(audio: fake);
    await c.initPlatform();

    expect(c.isEqEnabled, isTrue);
    expect(fake.lastEnabled, isNull); // Çalışan servisi durdurmadı/kesmedi.
  });

  testWidgets('K2: FPS Oyun profili seçilince başlık güncellenir',
      (tester) async {
    final c = await _controller();
    await tester.pumpWidget(EqualizerApp(controller: c));

    await tester.tap(find.text('Profiller').last);
    await tester.pumpAndSettle();
    await tester.tap(find.text('FPS Oyun'));
    await tester.pumpAndSettle();

    final title =
        tester.widget<Text>(find.byKey(const Key('activeProfileTitle')));
    expect(title.data, 'FPS Oyun');
    expect(c.current.bands, c.profileById('preset_fps')!.bands);
  });

  testWidgets('Hazır profil değiştirilmeden Kaydet pasif; değiştirilince kaydedilebilir',
      (tester) async {
    final c = await _controller();
    c.applyProfile('preset_fps');
    _setPhoneViewport(tester);
    await tester.pumpWidget(EqualizerApp(controller: c));

    final saveBtnBefore =
        tester.widget<FilledButton>(find.byKey(const Key('saveButton')));
    expect(saveBtnBefore.onPressed, isNull);

    c.setBand(0, 2);
    await tester.pumpAndSettle();

    await tester.ensureVisible(find.byKey(const Key('saveButton')));
    await tester.tap(find.byKey(const Key('saveButton')));
    await tester.pumpAndSettle();

    final field = find.byKey(const Key('profileNameField'));
    await tester.tap(field);
    await tester.pump();
    expect(tester.testTextInput.isVisible, isTrue);
    await tester.enterText(field, 'Oyun Ayarım');

    await tester.ensureVisible(find.byKey(const Key('saveProfile')));
    await tester.tap(find.byKey(const Key('saveProfile')));
    await tester.pumpAndSettle();

    expect(c.customProfiles.single.name, 'Oyun Ayarım');
    expect(c.customProfiles.single.isPreset, isFalse);
    expect(find.text('Oyun Ayarım'), findsOneWidget);
  });

  testWidgets('Sıfırla butonu ve çift dokunma ile tekil değer sıfırlama çalışır',
      (tester) async {
    final c = await _controller();
    c.setBand(0, 9);
    c.setPreamp(-6);
    c.setBalance(-0.8);
    c.setBassBoost(50);
    _setPhoneViewport(tester);
    await tester.pumpWidget(EqualizerApp(controller: c));

    // Çift dokunma: 32 Hz bandı -> 0 dB
    final band0Gain = find.descendant(
      of: find.byKey(const Key('band_0')),
      matching: find.text('+9'),
    );
    await tester.tap(band0Gain);
    await tester.pump(const Duration(milliseconds: 80));
    await tester.tap(band0Gain);
    await tester.pumpAndSettle();
    expect(c.current.bands[0], 0.0);

    // Çift dokunma: Preamp ve Denge -> 0
    for (final key in [const Key('preampHeader'), const Key('balanceHeader')]) {
      final header = find.byKey(key);
      await tester.tap(header);
      await tester.pump(const Duration(milliseconds: 80));
      await tester.tap(header);
      await tester.pumpAndSettle();
    }
    expect(c.current.preamp, 0.0);
    expect(c.current.balance, 0.0);

    // Kalan Bas Güçlendirme -> Sıfırla butonu tümünü sıfırlar ve pasif olur
    await tester.ensureVisible(find.byKey(const Key('resetButton')));
    await tester.tap(find.byKey(const Key('resetButton')));
    await tester.pumpAndSettle();
    expect(c.isFlat, isTrue);
    final resetBtn =
        tester.widget<OutlinedButton>(find.byKey(const Key('resetButton')));
    expect(resetBtn.onPressed, isNull);
  });

  test('K6: metin kodu ve JSON dosyası dışa/içe aktarma tüm ayarları korur',
      () async {
    final c = await _controller();
    c.setBand(1, 12);
    c.setBand(9, 12);
    c.setBassBoost(80);
    c.setVirtualizer(70);
    c.setPreamp(-6);
    c.setBalance(-1);
    final saved = c.createProfile('Özel Oyun Şarkı', c.current);

    final code = ProfileCodec.encode(saved);
    final jsonText = ProfileCodec.encodeJson(saved);
    expect(ProfileCodec.safeFileName(saved.name), 'ozel_oyun_sarki.json');

    c.deleteProfile(saved.id);
    expect(c.customProfiles, isEmpty);

    for (final payload in [code, jsonText]) {
      final decoded = ProfileCodec.decode(payload);
      expect(decoded.bands, saved.bands);
      expect(decoded.bassBoost, 80);
      expect(decoded.virtualizer, 70);
      expect(decoded.preamp, -6);
      expect(decoded.balance, -1);
    }

    final restored = c.importProfile(ProfileCodec.decode(code));
    expect(restored.name, 'Özel Oyun Şarkı');
  });

  test('K1/K4/K5/K7: ses efektleri ve arka plan anahtarı köprüye iletilir',
      () async {
    final fake = _FakeAudioBridge();
    addTearDown(fake.close);
    final c = await _controller(audio: fake);
    await c.initPlatform();

    c.setEqEnabled(true);
    await Future<void>.delayed(Duration.zero);
    expect(fake.lastEnabled, isTrue);
    expect(c.appState.keepAliveInBackground, isTrue);
    expect(c.audioStatus.serviceRunning, isTrue);

    c.setBand(1, 12);
    c.setBand(9, 10);
    c.setBassBoost(80);
    c.setVirtualizer(70);
    c.setPreamp(-8);
    c.setBalance(-1.0);
    expect(fake.bandCalls[1], 12);
    expect(fake.bandCalls[9], 10);
    expect(fake.lastBass, 80);
    expect(fake.lastVirtualizer, 70);
    expect(fake.lastPreamp, -8);
    expect(fake.lastBalance, -1.0);

    c.setKeepAliveInBackground(false);
    await Future<void>.delayed(Duration.zero);
    expect(fake.lastKeepAlive, isFalse);
    expect(c.audioStatus.serviceRunning, isFalse);
  });

  test('K3: gerçek cihaz akışı örnekleri temizler ve bağlanınca profili uygular',
      () async {
    final fake = _FakeAudioBridge()
      ..initialDevices = const AudioDevicesSnapshot(
        devices: [
          DetectedAudioDevice(
            deviceId: 'bt_AA:BB:CC',
            deviceName: 'Kulaklığım',
            kind: 'bluetooth',
            isConnected: false,
          ),
        ],
      );
    addTearDown(fake.close);

    final c = await _controller(audio: fake);
    await c.initPlatform();

    expect(c.deviceRules.map((r) => r.deviceId), ['bt_AA:BB:CC']);
    c.setDeviceProfile('bt_AA:BB:CC', 'preset_bass_boost');
    c.setDeviceAutoSwitch('bt_AA:BB:CC', true);
    await Future<void>.delayed(Duration.zero);
    expect(fake.syncedRules['bt_AA:BB:CC']?.id, 'preset_bass_boost');

    fake.events.add(const AudioDevicesSnapshot(
      devices: [
        DetectedAudioDevice(
          deviceId: 'bt_AA:BB:CC',
          deviceName: 'Kulaklığım',
          kind: 'bluetooth',
          isConnected: true,
        ),
      ],
      activeDeviceId: 'bt_AA:BB:CC',
      connectedDeviceId: 'bt_AA:BB:CC',
    ));
    await Future<void>.delayed(Duration.zero);

    expect(c.activeProfile?.name, 'Bass Boost');
    expect(c.connectedDeviceIds, contains('bt_AA:BB:CC'));
    expect(fake.lastApplied?.bassBoost, 60);
  });

  test('Arka planda değişen profil onAppResumed ile senkronize edilir',
      () async {
    final fake = _FakeAudioBridge();
    addTearDown(fake.close);
    final c = await _controller(audio: fake);
    await c.initPlatform();

    fake.pendingSync = const PendingBackgroundSync(
      profileId: 'preset_rock',
      deviceId: 'wired_headphones',
    );
    await c.onAppResumed();

    expect(c.activeProfile?.id, 'preset_rock');
    expect(c.appState.lastActiveDeviceId, 'wired_headphones');
  });

  testWidgets('Ses motoru kısıt mesajı EQ açıkken ana ekranda gösterilir',
      (tester) async {
    final fake = _FakeAudioBridge()
      ..nextStatus = const AudioEngineStatus(
        backend: 'legacy_equalizer',
        hardwareBandCount: 5,
        supportsPreamp: true,
        supportsBalance: false,
        message: 'Klasik 5 bant yedeği aktif.',
      );
    addTearDown(fake.close);
    final c = await _controller(audio: fake);
    await c.initPlatform();
    c.setEqEnabled(true);
    await tester.pumpWidget(EqualizerApp(controller: c));
    await tester.pumpAndSettle();

    expect(find.text('Klasik 5 bant yedeği aktif.'), findsOneWidget);
  });
}

import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

import '../models/app_state.dart';
import '../models/device_rule.dart';
import '../models/profile.dart';

/// Cihazda kalıcı yerel depolama (SPEC §5 "Veri nerede durur?", SPEC §6).
///
/// Yalnızca kullanıcının oluşturduğu özel profiller saklanır; hazır profiller
/// koddan (`Presets`) gelir. Ayrıca son kullanılan ayarlar (aktif bant
/// değerleri) K1 gereği "uygulama yeniden açıldığında kaydırıcılar son
/// bırakılan değerlerde kalsın" diye ayrı bir anahtarda tutulur.
class StorageService {
  static const String _kCustomProfiles = 'custom_profiles';
  static const String _kDeviceRules = 'device_rules';
  static const String _kAppState = 'app_state';
  static const String _kCurrentSettings = 'current_settings';

  final SharedPreferences _prefs;

  StorageService._(this._prefs);

  static Future<StorageService> create() async {
    final prefs = await SharedPreferences.getInstance();
    return StorageService._(prefs);
  }

  // ---- Özel profiller ----

  List<Profile> loadCustomProfiles() {
    return _decodeList(_kCustomProfiles, Profile.fromJson);
  }

  Future<void> saveCustomProfiles(List<Profile> profiles) {
    return _prefs.setString(
      _kCustomProfiles,
      jsonEncode(profiles.map((p) => p.toJson()).toList()),
    );
  }

  // ---- Cihaz eşleşmeleri ----

  List<DeviceRule> loadDeviceRules() {
    return _decodeList(_kDeviceRules, DeviceRule.fromJson);
  }

  Future<void> saveDeviceRules(List<DeviceRule> rules) {
    return _prefs.setString(
      _kDeviceRules,
      jsonEncode(rules.map((r) => r.toJson()).toList()),
    );
  }

  // ---- Uygulama durumu ----

  AppState loadAppState() {
    final raw = _prefs.getString(_kAppState);
    if (raw == null) return const AppState();
    try {
      return AppState.fromJson(jsonDecode(raw) as Map<String, dynamic>);
    } catch (_) {
      return const AppState();
    }
  }

  Future<void> saveAppState(AppState state) {
    return _prefs.setString(_kAppState, jsonEncode(state.toJson()));
  }

  // ---- Ana ekrandaki son ayarlar (K1) ----

  Profile? loadCurrentSettings() {
    final raw = _prefs.getString(_kCurrentSettings);
    if (raw == null) return null;
    try {
      return Profile.fromJson(jsonDecode(raw) as Map<String, dynamic>);
    } catch (_) {
      return null;
    }
  }

  Future<void> saveCurrentSettings(Profile settings) {
    return _prefs.setString(_kCurrentSettings, jsonEncode(settings.toJson()));
  }

  // ---- Yardımcı ----

  List<T> _decodeList<T>(
    String key,
    T Function(Map<String, dynamic>) fromJson,
  ) {
    final raw = _prefs.getString(key);
    if (raw == null) return [];
    try {
      final list = jsonDecode(raw) as List;
      final result = <T>[];
      for (final item in list) {
        try {
          result.add(fromJson(item as Map<String, dynamic>));
        } catch (_) {
          // Bozuk tek kayıt tüm listeyi düşürmesin.
        }
      }
      return result;
    } catch (_) {
      return [];
    }
  }
}

import 'dart:convert';

import '../models/profile.dart';

/// Profilleri paylaşılabilir metin koduna / JSON dosyasına çevirir ve geri okur
/// (SPEC §2.1-6, §8).
///
/// Biçim: `EQP1:` + base64url(JSON). Ham JSON (`.json` dosyaları dahil) da
/// doğrudan içe aktarılabilir.
class ProfileCodec {
  ProfileCodec._();

  static const String prefix = 'EQP1:';

  static Map<String, dynamic> _exportMap(Profile profile) {
    return profile.toJson()
      ..remove('id')
      ..remove('isPreset');
  }

  static String encode(Profile profile) {
    final bytes = utf8.encode(jsonEncode(_exportMap(profile)));
    return '$prefix${base64Url.encode(bytes)}';
  }

  /// Dosya paylaşımı için okunabilir (girintili) JSON çıktısı üretir.
  static String encodeJson(Profile profile) {
    const encoder = JsonEncoder.withIndent('  ');
    return encoder.convert(_exportMap(profile));
  }

  /// Profil adından güvenli bir `.json` dosya adı üretir.
  static String safeFileName(String profileName) {
    const map = {
      'ç': 'c', 'Ç': 'c',
      'ğ': 'g', 'Ğ': 'g',
      'ı': 'i', 'İ': 'i',
      'ö': 'o', 'Ö': 'o',
      'ş': 's', 'Ş': 's',
      'ü': 'u', 'Ü': 'u',
    };
    final buf = StringBuffer();
    for (final rune in profileName.trim().runes) {
      final ch = String.fromCharCode(rune);
      buf.write(map[ch] ?? ch.toLowerCase());
    }
    final slug = buf
        .toString()
        .replaceAll(RegExp(r'[^a-z0-9]+'), '_')
        .replaceAll(RegExp(r'^_+|_+$'), '');
    return '${slug.isEmpty ? 'ekolayzer_profili' : slug}.json';
  }

  /// Geçersiz kodda veya JSON'da [FormatException] fırlatır.
  static Profile decode(String code) {
    final text = code.trim();
    if (text.isEmpty) {
      throw const FormatException('Kod boş.');
    }
    try {
      final String jsonText;
      if (text.startsWith(prefix)) {
        var payload = text.substring(prefix.length).replaceAll(RegExp(r'\s'), '');
        payload = base64Url.normalize(payload);
        jsonText = utf8.decode(base64Url.decode(payload));
      } else if (text.startsWith('{')) {
        jsonText = text;
      } else {
        throw const FormatException('Tanınmayan kod biçimi.');
      }
      final map = jsonDecode(jsonText) as Map<String, dynamic>;
      map['id'] = 'imported';
      map['isPreset'] = false;
      map['name'] ??= 'İçe Aktarılan';
      return Profile.fromJson(map);
    } on FormatException {
      rethrow;
    } catch (_) {
      throw const FormatException('Geçersiz profil kodu.');
    }
  }
}

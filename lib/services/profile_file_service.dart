import 'dart:convert';
import 'dart:typed_data';

import 'package:file_picker/file_picker.dart';
import 'package:share_plus/share_plus.dart';

import '../models/profile.dart';
import 'profile_codec.dart';

/// Profilleri `.json` dosyası olarak paylaşma ve dosyadan içe aktarma servisi
/// (SPEC §2.1-6, §6 `file_picker` & `share_plus`).
class ProfileFileService {
  ProfileFileService._();

  /// Tek bir profil JSON'ı birkaç yüz bayttır; yanlış seçilen büyük dosyaları
  /// bellek tüketmeden reddetmek için üst sınır (256 KB).
  static const int maxFileBytes = 256 * 1024;

  /// Profili `.json` dosyası olarak sistem paylaşım penceresiyle dışa aktarır.
  static Future<ShareResult> shareProfile(Profile profile) {
    final fileName = ProfileCodec.safeFileName(profile.name);
    final json = ProfileCodec.encodeJson(profile);
    final bytes = Uint8List.fromList(utf8.encode(json));
    final file = XFile.fromData(
      bytes,
      mimeType: 'application/json',
      name: fileName,
    );
    return SharePlus.instance.share(
      ShareParams(
        files: [file],
        fileNameOverrides: [fileName],
        title: 'Ekolayzer profili paylaş',
        subject: '${profile.name} - Ekolayzer Profili',
      ),
    );
  }

  /// Kullanıcıdan bir profil dosyası (`.json` veya `EQP1:` içeren metin) seçmesini
  /// ister. Kullanıcı vazgeçerse `null` döner; dosya geçersizse [FormatException]
  /// fırlatır.
  static Future<Profile?> pickProfile() async {
    // Android dosya yöneticilerinde MIME farklılıkları yüzünden `.json`
    // dosyaları bazen pasif görünebildiğinden FileType.any kullanılır.
    final picked = await FilePicker.pickFile(
      dialogTitle: 'Profil dosyası seçin',
      type: FileType.any,
    );
    if (picked == null) return null;

    final size = await picked.length();
    if (size != null && size > maxFileBytes) {
      throw const FormatException(
        'Seçilen dosya çok büyük; geçerli bir profil dosyası değil.',
      );
    }

    final bytes = await picked.readAsBytes();
    if (bytes.length > maxFileBytes) {
      throw const FormatException(
        'Seçilen dosya çok büyük; geçerli bir profil dosyası değil.',
      );
    }

    final String content;
    try {
      content = utf8.decode(bytes);
    } on FormatException {
      throw const FormatException('Dosya geçerli bir metin/JSON dosyası değil.');
    }

    return ProfileCodec.decode(content);
  }
}

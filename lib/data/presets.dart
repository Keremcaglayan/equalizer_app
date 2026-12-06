import '../models/profile.dart';

/// Hazır müzik ve oyun profilleri (SPEC §2.1-2).
/// Bant sırası: 32, 64, 125, 250, 500, 1k, 2k, 4k, 8k, 16k Hz (dB).
class Presets {
  Presets._();

  static final DateTime _epoch = DateTime(2026, 12, 6);

  static Profile _preset(
    String id,
    String name,
    List<double> bands, {
    int bassBoost = 0,
    int virtualizer = 0,
  }) =>
      Profile(
        id: id,
        name: name,
        isPreset: true,
        bands: bands,
        bassBoost: bassBoost,
        virtualizer: virtualizer,
        createdAt: _epoch,
      );

  static final List<Profile> all = [
    _preset('preset_rock', 'Rock',
        [5, 4, 3, 1, -1, -1, 1, 3, 4, 5]),
    _preset('preset_pop', 'Pop',
        [-1, 0, 2, 4, 5, 4, 2, 0, -1, -1]),
    _preset('preset_jazz', 'Caz',
        [3, 2, 1, 2, -1, -1, 0, 1, 2, 3]),
    _preset('preset_classical', 'Klasik',
        [4, 3, 2, 1, -1, -1, 0, 2, 3, 4]),
    _preset('preset_bass_boost', 'Bass Boost',
        [8, 7, 5, 3, 1, 0, 0, 0, 0, 0],
        bassBoost: 60),
    // FPS: ayak sesi/çevre sesleri (2–8 kHz) öne, patlama basları geri.
    _preset('preset_fps', 'FPS Oyun',
        [-4, -3, -2, 0, 1, 2, 4, 6, 5, 3],
        virtualizer: 50),
  ];

  static Profile? byId(String id) {
    for (final p in all) {
      if (p.id == id) return p;
    }
    return null;
  }
}

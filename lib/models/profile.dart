/// Ekolayzer profili (SPEC §5 – `Profile`).
class Profile {
  /// 10 bandın merkez frekansları (Hz) – SPEC §2.1-1: 32 Hz – 16 kHz.
  static const List<int> bandFrequencies = [
    32, 64, 125, 250, 500, 1000, 2000, 4000, 8000, 16000,
  ];
  static const int bandCount = 10;

  /// Bant kazanç aralığı (dB).
  static const double minBandGain = -12.0;
  static const double maxBandGain = 12.0;

  /// Preamp aralığı (dB).
  static const double minPreamp = -12.0;
  static const double maxPreamp = 12.0;

  final String id;
  final String name;
  final bool isPreset;

  /// 10 adet dB kazanç değeri (32 Hz → 16 kHz).
  final List<double> bands;

  /// Bas güçlendirme seviyesi, yüzde (0–100).
  final int bassBoost;

  /// Sanallaştırıcı seviyesi, yüzde (0–100).
  final int virtualizer;

  /// Ön yükseltici kazancı (dB).
  final double preamp;

  /// Kanal dengesi: -1.0 (tam sol) … 0.0 (orta) … 1.0 (tam sağ).
  final double balance;

  final DateTime createdAt;

  Profile({
    required this.id,
    required this.name,
    required this.isPreset,
    required List<double> bands,
    this.bassBoost = 0,
    this.virtualizer = 0,
    this.preamp = 0.0,
    this.balance = 0.0,
    required this.createdAt,
  })  : assert(bands.length == bandCount, 'Profil tam 10 bant içermelidir.'),
        bands = List.unmodifiable(bands);

  /// Tüm değerleri nötr (0 dB) olan düz profil.
  factory Profile.flat({
    required String id,
    String name = 'Düz',
    bool isPreset = false,
  }) {
    return Profile(
      id: id,
      name: name,
      isPreset: isPreset,
      bands: List.filled(bandCount, 0.0),
      createdAt: DateTime.now(),
    );
  }

  Profile copyWith({
    String? id,
    String? name,
    bool? isPreset,
    List<double>? bands,
    int? bassBoost,
    int? virtualizer,
    double? preamp,
    double? balance,
    DateTime? createdAt,
  }) {
    return Profile(
      id: id ?? this.id,
      name: name ?? this.name,
      isPreset: isPreset ?? this.isPreset,
      bands: bands ?? this.bands,
      bassBoost: bassBoost ?? this.bassBoost,
      virtualizer: virtualizer ?? this.virtualizer,
      preamp: preamp ?? this.preamp,
      balance: balance ?? this.balance,
      createdAt: createdAt ?? this.createdAt,
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'name': name,
        'isPreset': isPreset,
        'bands': bands,
        'bassBoost': bassBoost,
        'virtualizer': virtualizer,
        'preamp': preamp,
        'balance': balance,
        'createdAt': createdAt.toIso8601String(),
      };

  factory Profile.fromJson(Map<String, dynamic> json) {
    final rawBands = (json['bands'] as List).map((e) => (e as num).toDouble());
    final bands = rawBands
        .map((g) => g.clamp(minBandGain, maxBandGain).toDouble())
        .toList();
    if (bands.length != bandCount) {
      throw const FormatException('Profil tam 10 bant içermelidir.');
    }
    return Profile(
      id: json['id'] as String,
      name: json['name'] as String,
      isPreset: json['isPreset'] as bool? ?? false,
      bands: bands,
      bassBoost: ((json['bassBoost'] as num?) ?? 0).toInt().clamp(0, 100),
      virtualizer: ((json['virtualizer'] as num?) ?? 0).toInt().clamp(0, 100),
      preamp: ((json['preamp'] as num?) ?? 0)
          .toDouble()
          .clamp(minPreamp, maxPreamp)
          .toDouble(),
      balance:
          ((json['balance'] as num?) ?? 0).toDouble().clamp(-1.0, 1.0).toDouble(),
      createdAt: DateTime.tryParse(json['createdAt'] as String? ?? '') ??
          DateTime.now(),
    );
  }
}

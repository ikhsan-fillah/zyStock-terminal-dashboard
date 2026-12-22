import 'json_helper.dart';

/// Kategori sinyal model (`ml_prediction.signal`, `ml_cycle.signal5/10`).
///
/// `peluang` bila prob >= base + 0,05; `risiko` bila prob <= base - 0,05;
/// selain itu `netral`. Selalu tampilkan dengan `base_rate` dan label "bukan
/// saran investasi".
enum SinyalMl {
  /// prob >= base + 0,05.
  peluang,

  /// Di antara keduanya.
  netral,

  /// prob <= base - 0,05.
  risiko;

  /// Membaca nilai teks kontrak. Nilai lain melempar [ArgumentError].
  static SinyalMl dariTeks(String teks) => switch (teks.trim()) {
        'peluang' => SinyalMl.peluang,
        'netral' => SinyalMl.netral,
        'risiko' => SinyalMl.risiko,
        _ => throw ArgumentError('sinyal tidak dikenal'),
      };
}

/// Satu pendorong skor di `drivers`: `{feature, value, contribution}`.
/// `contribution` dalam log-odds.
class MlDriver {
  /// Membuat pendorong.
  const MlDriver({required this.feature, this.value, this.contribution});

  /// Membaca satu objek `drivers`. Wajib: `feature`.
  factory MlDriver.fromJson(Map<String, dynamic> json) {
    final p = PembacaJson('ml_prediction.drivers', json);
    return MlDriver(
      feature: p.teks('feature'),
      value: p.desimalOpsional('value'),
      contribution: p.desimalOpsional('contribution'),
    );
  }

  /// Nama fitur.
  final String feature;

  /// Nilai fitur.
  final double? value;

  /// Kontribusi (log-odds).
  final double? contribution;
}

/// Membaca larik `drivers` (jsonb). Elemen yang bukan objek melempar
/// [ParsingGalat].
List<MlDriver>? bacaDrivers(PembacaJson p, String kolom) {
  final daftar = p.daftarOpsional(kolom);
  if (daftar == null) return null;
  return [
    for (final e in daftar)
      if (e is Map)
        MlDriver.fromJson(Map<String, dynamic>.from(e))
      else
        throw ParsingGalat(
            p.tabel, kolom, 'elemen bukan objek (tipe ${e.runtimeType})'),
  ];
}

/// Satu prediksi harian model produksi (`ml_prediction`, milik pengguna).
class MlPrediction {
  /// Membuat prediksi.
  const MlPrediction({
    required this.ticker,
    required this.tradeDate,
    required this.modelVersion,
    this.id,
    this.horizonDays,
    this.probUp,
    this.baseRate,
    this.signal,
    this.upperPct,
    this.lowerPct,
    this.closePrice,
    this.drivers,
    this.createdAt,
    this.outcomeDate,
    this.outcomeEntry,
    this.outcomeExit,
    this.outcomeRetNet,
    this.outcomeWin,
    this.outcomeHitUpper,
    this.outcomeCheckedAt,
  });

  /// Membaca baris `ml_prediction`. Wajib: `ticker`, `trade_date`,
  /// `model_version`. `user_id` tidak dibaca.
  factory MlPrediction.fromJson(Map<String, dynamic> json) {
    final p = PembacaJson(tabel, json);
    final sinyal = p.teksOpsional('signal');
    return MlPrediction(
      id: p.teksOpsional('id'),
      ticker: p.teks('ticker'),
      tradeDate: p.tanggal('trade_date'),
      modelVersion: p.teks('model_version'),
      horizonDays: p.bulatOpsional('horizon_days'),
      probUp: p.desimalOpsional('prob_up'),
      baseRate: p.desimalOpsional('base_rate'),
      signal: sinyal == null || sinyal.trim().isEmpty
          ? null
          : _sinyal(sinyal, p.tabel),
      upperPct: p.desimalOpsional('upper_pct'),
      lowerPct: p.desimalOpsional('lower_pct'),
      closePrice: p.desimalOpsional('close_price'),
      drivers: bacaDrivers(p, 'drivers'),
      createdAt: p.waktuOpsional('created_at'),
      outcomeDate: p.tanggalOpsional('outcome_date'),
      outcomeEntry: p.desimalOpsional('outcome_entry'),
      outcomeExit: p.desimalOpsional('outcome_exit'),
      outcomeRetNet: p.desimalOpsional('outcome_ret_net'),
      outcomeWin: p.boolOpsional('outcome_win'),
      outcomeHitUpper: p.boolOpsional('outcome_hit_upper'),
      outcomeCheckedAt: p.waktuOpsional('outcome_checked_at'),
    );
  }

  static SinyalMl _sinyal(String teks, String tabel) {
    try {
      return SinyalMl.dariTeks(teks);
    } on ArgumentError {
      throw ParsingGalat(tabel, 'signal', 'nilai tidak dikenal');
    }
  }

  /// Nama tabel.
  static const String tabel = 'ml_prediction';

  /// Kolom untuk `select(...)`, satu per satu (tanpa `user_id`).
  static const String kolomSelect =
      'id, ticker, trade_date, model_version, horizon_days, prob_up, '
      'base_rate, signal, upper_pct, lower_pct, close_price, drivers, '
      'created_at, outcome_date, outcome_entry, outcome_exit, '
      'outcome_ret_net, outcome_win, outcome_hit_upper, outcome_checked_at';

  /// Kolom minimal untuk rekam jejak (semua saham, tanpa `drivers`): kunci,
  /// tanggal, dan hasil nyata. Kolom lain tidak ikut terbaca.
  static const String kolomRekamJejak =
      'ticker, trade_date, model_version, outcome_date, outcome_ret_net, '
      'outcome_win';

  /// Kolom untuk kalibrasi skor (semua saham, tanpa `drivers`): skor, base rate,
  /// dan apakah batas atas tersentuh. Terpisah dari [kolomRekamJejak] supaya
  /// panel lain tidak ikut berubah.
  static const String kolomKalibrasi =
      'ticker, trade_date, model_version, prob_up, base_rate, outcome_date, '
      'outcome_hit_upper';

  /// Kunci baris.
  final String? id;

  /// Kode saham.
  final String ticker;

  /// Hari sinyal (tanggal bursa WIB).
  final DateTime tradeDate;

  /// Versi model, mis. `ml-logit-ta-tb10-2026-11-01`.
  final String modelVersion;

  /// Horizon dalam hari bursa (10).
  final int? horizonDays;

  /// Peluang harga menyentuh batas ATAS lebih dulu daripada batas bawah dalam
  /// [horizonDays] hari bursa. BUKAN peluang harga naik. Pecahan 0-1.
  /// Bandingkan dengan [baseRate] (sekitar 0,27), bukan dengan 0,5.
  final double? probUp;

  /// Peluang rata-rata di data latih (sekitar 0,27).
  final double? baseRate;

  /// Kategori sinyal.
  final SinyalMl? signal;

  /// Jarak batas atas dari [closePrice] (pecahan).
  final double? upperPct;

  /// Jarak batas bawah dari [closePrice] (pecahan).
  final double? lowerPct;

  /// Harga tutup pada hari sinyal.
  final double? closePrice;

  /// Empat fitur dengan kontribusi terbesar. Null bila kolom kosong.
  final List<MlDriver>? drivers;

  /// Waktu baris dibuat.
  final DateTime? createdAt;

  /// Tanggal hasil nyata. NULL selama belum selesai (sesudah hari ke-10).
  final DateTime? outcomeDate;

  /// Harga masuk hasil nyata (buka hari berikutnya).
  final double? outcomeEntry;

  /// Harga keluar hasil nyata (penutupan hari ke-10).
  final double? outcomeExit;

  /// Hasil bersih (pecahan), sudah dikurangi biaya 0,4%.
  final double? outcomeRetNet;

  /// Menang atau tidak. NULL selama belum selesai.
  final bool? outcomeWin;

  /// Apakah batas atas tersentuh.
  final bool? outcomeHitUpper;

  /// Waktu hasil diperiksa.
  final DateTime? outcomeCheckedAt;

  /// Apakah hasil nyata sudah terisi.
  bool get selesai => outcomeDate != null;

  /// [probUp] dikurangi [baseRate]; null bila salah satunya kosong.
  double? get selisihDariBase =>
      (probUp == null || baseRate == null) ? null : probUp! - baseRate!;
}

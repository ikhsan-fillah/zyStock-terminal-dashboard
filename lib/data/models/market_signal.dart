import 'json_helper.dart';

/// Satu baris `market_signal` (IHSG, SELECT semua pengguna login).
///
/// Tabel ini SAAT INI 0 BARIS dan tetap kosong sampai ada model `ml-ihsg-%`
/// yang lolos gate. Anggap boleh kosong.
///
/// Kolom berita `news_*` SENGAJA tidak dimuat: kontrak hanya menyebut polanya
/// (nilainya 0/NULL karena pengambilan berita dimatikan), nama persisnya tidak
/// tercatat. PERLU DICEK. Bentuk `drivers` di tabel ini juga tidak dijelaskan,
/// jadi disimpan mentah.
class MarketSignal {
  /// Membuat sinyal pasar.
  const MarketSignal({
    required this.tradeDate,
    required this.modelVersion,
    this.horizonDays,
    this.probUp,
    this.baseUp,
    this.probDown,
    this.baseDown,
    this.kondisi,
    this.upperPct,
    this.lowerPct,
    this.closePrice,
    this.drivers,
    this.note,
    this.createdAt,
  });

  /// Membaca baris `market_signal`. Wajib: `trade_date`, `model_version`.
  factory MarketSignal.fromJson(Map<String, dynamic> json) {
    final p = PembacaJson(tabel, json);
    return MarketSignal(
      tradeDate: p.tanggal('trade_date'),
      modelVersion: p.teks('model_version'),
      horizonDays: p.bulatOpsional('horizon_days'),
      probUp: p.desimalOpsional('prob_up'),
      baseUp: p.desimalOpsional('base_up'),
      probDown: p.desimalOpsional('prob_down'),
      baseDown: p.desimalOpsional('base_down'),
      kondisi: p.teksOpsional('kondisi'),
      upperPct: p.desimalOpsional('upper_pct'),
      lowerPct: p.desimalOpsional('lower_pct'),
      closePrice: p.desimalOpsional('close_price'),
      drivers: p.daftarOpsional('drivers'),
      note: p.teksOpsional('note'),
      createdAt: p.waktuOpsional('created_at'),
    );
  }

  /// Nama tabel.
  static const String tabel = 'market_signal';

  /// Kolom untuk `select(...)`, satu per satu.
  static const String kolomSelect =
      'trade_date, model_version, horizon_days, prob_up, base_up, prob_down, '
      'base_down, kondisi, upper_pct, lower_pct, close_price, drivers, note, '
      'created_at';

  /// Tanggal bursa.
  final DateTime tradeDate;

  /// Versi model.
  final String modelVersion;

  /// Horizon (hari bursa).
  final int? horizonDays;

  /// Peluang menyentuh batas atas lebih dulu (pecahan 0-1).
  final double? probUp;

  /// Peluang rata-rata data latih untuk sisi atas.
  final double? baseUp;

  /// Peluang menyentuh batas bawah lebih dulu.
  final double? probDown;

  /// Peluang rata-rata data latih untuk sisi bawah.
  final double? baseDown;

  /// Teks kondisi.
  final String? kondisi;

  /// Jarak batas atas (pecahan).
  final double? upperPct;

  /// Jarak batas bawah (pecahan).
  final double? lowerPct;

  /// Harga tutup.
  final double? closePrice;

  /// Pendorong skor, mentah (bentuk tidak didokumentasikan).
  final List<dynamic>? drivers;

  /// Catatan.
  final String? note;

  /// Waktu dibuat.
  final DateTime? createdAt;
}

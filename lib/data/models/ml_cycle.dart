import 'json_helper.dart';
import 'ml_prediction.dart';

/// Status revisi hari ke-5 (`ml_cycle.rev_state`).
enum StatusRevisi {
  /// Dihitung model.
  diperbarui,

  /// Batas atas tersentuh (prob 1).
  atasTersentuh,

  /// Batas bawah tersentuh (prob 0).
  bawahTersentuh;

  /// Membaca nilai teks kontrak. Nilai lain melempar [ArgumentError].
  static StatusRevisi dariTeks(String teks) => switch (teks.trim()) {
        'diperbarui' => StatusRevisi.diperbarui,
        'atas_tersentuh' => StatusRevisi.atasTersentuh,
        'bawah_tersentuh' => StatusRevisi.bawahTersentuh,
        _ => throw ArgumentError('status revisi tidak dikenal'),
      };
}

/// Satu siklus ML (`ml_cycle`, milik pengguna): prediksi 10 hari dikunci di
/// hari ke-0, prediksi 5 hari (boleh kosong), dan status revisi.
///
/// Hanya kolom yang dipakai panel ML yang dimuat. SENGAJA tidak dimuat:
/// - `rev_prob` dan kolom `rev_*` lain: saat `diperbarui` hampir sepenuhnya
///   fungsi jarak harga ke batas, JANGAN ditampilkan sebagai "akurasi model";
/// - `drivers5`;
/// - hasil nyata `out5_*` dan `out10_*`: kontrak hanya menyebut polanya
///   ("sama seperti outcome_*"), nama kolom persisnya tidak tercatat.
///   PERLU DICEK sebelum dibaca;
/// - kolom penanda saham (kontrak menyebut "satu baris per siklus per
///   saham", tetapi nama kolomnya tidak tercatat). PERLU DICEK. Karena itu
///   [MlRepository.siklus] belum bisa memfilter per saham di sisi live.
class MlCycle {
  /// Membuat siklus.
  const MlCycle({
    required this.cycleStart,
    this.close0,
    this.model10,
    this.prob10,
    this.base10,
    this.signal10,
    this.upper10,
    this.lower10,
    this.model5,
    this.prob5,
    this.base5,
    this.signal5,
    this.upper5,
    this.lower5,
    this.revDate,
    this.revState,
  });

  /// Membaca baris `ml_cycle`. Wajib: `cycle_start`.
  factory MlCycle.fromJson(Map<String, dynamic> json) {
    final p = PembacaJson(tabel, json);
    return MlCycle(
      cycleStart: p.tanggal('cycle_start'),
      close0: p.desimalOpsional('close0'),
      model10: p.teksOpsional('model10'),
      prob10: p.desimalOpsional('prob10'),
      base10: p.desimalOpsional('base10'),
      signal10: _sinyal(p, 'signal10'),
      upper10: p.desimalOpsional('upper10'),
      lower10: p.desimalOpsional('lower10'),
      model5: p.teksOpsional('model5'),
      prob5: p.desimalOpsional('prob5'),
      base5: p.desimalOpsional('base5'),
      signal5: _sinyal(p, 'signal5'),
      upper5: p.desimalOpsional('upper5'),
      lower5: p.desimalOpsional('lower5'),
      revDate: p.tanggalOpsional('rev_date'),
      revState: _revisi(p),
    );
  }

  static SinyalMl? _sinyal(PembacaJson p, String kolom) {
    final teks = p.teksOpsional(kolom);
    if (teks == null || teks.trim().isEmpty) return null;
    try {
      return SinyalMl.dariTeks(teks);
    } on ArgumentError {
      throw ParsingGalat(p.tabel, kolom, 'nilai tidak dikenal');
    }
  }

  static StatusRevisi? _revisi(PembacaJson p) {
    final teks = p.teksOpsional('rev_state');
    if (teks == null || teks.trim().isEmpty) return null;
    try {
      return StatusRevisi.dariTeks(teks);
    } on ArgumentError {
      throw ParsingGalat(p.tabel, 'rev_state', 'nilai tidak dikenal');
    }
  }

  /// Nama tabel.
  static const String tabel = 'ml_cycle';

  /// Kolom untuk `select(...)`, satu per satu.
  static const String kolomSelect =
      'cycle_start, close0, model10, prob10, base10, signal10, upper10, '
      'lower10, model5, prob5, base5, signal5, upper5, lower5, rev_date, '
      'rev_state';

  /// Hari sinyal.
  final DateTime cycleStart;

  /// Harga tutup hari sinyal.
  final double? close0;

  /// Model 10 hari.
  final String? model10;

  /// Peluang menyentuh batas ATAS lebih dulu (bukan peluang naik), 10 hari.
  final double? prob10;

  /// Peluang rata-rata data latih, 10 hari.
  final double? base10;

  /// Sinyal 10 hari.
  final SinyalMl? signal10;

  /// Batas atas 10 hari (pecahan).
  final double? upper10;

  /// Batas bawah 10 hari (pecahan).
  final double? lower10;

  /// Model 5 hari; NULL bila model 5 hari tidak aktif.
  final String? model5;

  /// Peluang menyentuh batas atas lebih dulu, 5 hari.
  final double? prob5;

  /// Peluang rata-rata data latih, 5 hari.
  final double? base5;

  /// Sinyal 5 hari.
  final SinyalMl? signal5;

  /// Batas atas 5 hari (pecahan).
  final double? upper5;

  /// Batas bawah 5 hari (pecahan).
  final double? lower5;

  /// Tanggal revisi hari ke-5.
  final DateTime? revDate;

  /// Status revisi hari ke-5.
  final StatusRevisi? revState;
}

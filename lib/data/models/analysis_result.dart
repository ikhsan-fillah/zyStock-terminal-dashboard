import 'json_helper.dart';

/// Satu baris `analysis_result` (milik pengguna): catatan aturan dan ML
/// otomatis dari cron, serta analisa swing Claude yang dijalankan manual
/// (memakai `rule_version` lain). JANGAN dihapus.
///
/// Tabel ini TIDAK memuat entry, SL, TP1, TP2, keyakinan, atau hasil (Q6).
/// Karena itu [SwingAnalisa] hanya terisi dari implementasi contoh.
/// `broker_note` bisa berisi data broker lama yang tabel pendukungnya sudah
/// dikosongkan (18 Nov 2026).
class AnalysisResult {
  /// Membuat hasil analisa.
  const AnalysisResult({
    required this.id,
    required this.ticker,
    required this.tradeDate,
    this.rangeLabel,
    this.kondisi,
    this.technicalNote,
    this.brokerNote,
    this.ruleVersion,
    this.createdAt,
  });

  /// Membaca baris `analysis_result`. Wajib: `id`, `ticker`, `trade_date`.
  factory AnalysisResult.fromJson(Map<String, dynamic> json) {
    final p = PembacaJson(tabel, json);
    return AnalysisResult(
      id: p.teks('id'),
      ticker: p.teks('ticker'),
      tradeDate: p.tanggal('trade_date'),
      rangeLabel: p.teksOpsional('range_label'),
      kondisi: p.teksOpsional('kondisi'),
      technicalNote: p.teksOpsional('technical_note'),
      brokerNote: p.teksOpsional('broker_note'),
      ruleVersion: p.teksOpsional('rule_version'),
      createdAt: p.waktuOpsional('created_at'),
    );
  }

  /// Nama tabel.
  static const String tabel = 'analysis_result';

  /// Kolom untuk `select(...)` (tanpa `user_id`).
  static const String kolomSelect =
      'id, ticker, trade_date, range_label, kondisi, technical_note, '
      'broker_note, rule_version, created_at';

  /// Kunci baris (tipe di database tidak tercatat; dibaca sebagai teks).
  final String id;

  /// Kode saham.
  final String ticker;

  /// Tanggal bursa.
  final DateTime tradeDate;

  /// `Latest` | `7D` | `1M` | `3M`.
  final String? rangeLabel;

  /// Kondisi.
  final String? kondisi;

  /// Catatan teknikal.
  final String? technicalNote;

  /// Catatan broker (bisa data lama).
  final String? brokerNote;

  /// Versi aturan atau model penghasil catatan.
  final String? ruleVersion;

  /// Waktu dibuat.
  final DateTime? createdAt;
}

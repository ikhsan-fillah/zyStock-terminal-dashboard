import 'json_helper.dart';

/// Metadata satu model (`ml_model`, SELECT semua pengguna login).
///
/// Kolom `params` (koefisien, besar) SENGAJA tidak dibaca dan tidak boleh
/// ada di `select`. Jangan memakai `select('*')` untuk ML.
class MlModelInfo {
  /// Membuat info model.
  const MlModelInfo({
    required this.version,
    this.trainedAt,
    this.horizonDays,
    this.isActive,
    this.metrics,
  });

  /// Membaca baris `ml_model`. Wajib: `version`.
  factory MlModelInfo.fromJson(Map<String, dynamic> json) {
    final p = PembacaJson(tabel, json);
    return MlModelInfo(
      version: p.teks('version'),
      trainedAt: p.waktuOpsional('trained_at'),
      horizonDays: p.bulatOpsional('horizon_days'),
      isActive: p.boolOpsional('is_active'),
      metrics: p.petaOpsional('metrics'),
    );
  }

  /// Nama tabel.
  static const String tabel = 'ml_model';

  /// Kolom untuk `select(...)`. TANPA `params`.
  static const String kolomSelect =
      'version, trained_at, horizon_days, is_active, metrics';

  /// Versi model.
  final String version;

  /// Waktu pelatihan.
  final DateTime? trainedAt;

  /// Horizon (hari bursa).
  final int? horizonDays;

  /// Apakah aktif. Aktivasi kandidat manual lewat repo ML, bukan dari aplikasi.
  final bool? isActive;

  /// Metrik (jsonb; kunci yang terlihat: `folds`, `backtest`, `gate`).
  final Map<String, dynamic>? metrics;
}

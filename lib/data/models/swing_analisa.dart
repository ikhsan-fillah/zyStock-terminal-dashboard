/// Hasil analisa swing.
///
/// Seluruhnya PERLU SKEMA (Q6): `analysis_result` tidak punya kolom entry, SL,
/// TP1, TP2, keyakinan, atau hasil. Hanya dipakai oleh implementasi contoh
/// sampai skemanya diputuskan di thread ML (lihat `docs/permintaan-skema.md`).
library;

/// Hasil akhir sebuah analisa swing (Lampiran C.10).
enum HasilSwing {
  /// Masih berjalan.
  berjalan,

  /// TP1 tercapai.
  tp1,

  /// TP2 tercapai.
  tp2,

  /// Cut loss.
  cutLoss,

  /// Sideways.
  sideways,
}

/// Satu analisa swing (PERLU SKEMA, Q6).
class SwingAnalisa {
  /// Membuat analisa swing.
  const SwingAnalisa({
    required this.ticker,
    required this.tanggal,
    this.bias,
    this.zonaBawah,
    this.zonaAtas,
    this.sl,
    this.tp1,
    this.tp2,
    this.keyakinan,
    this.argumen = const [],
    this.syaratBatal,
    this.hasil,
  }) : assert(
          keyakinan == null || (keyakinan >= 1 && keyakinan <= 5),
          'keyakinan 1 sampai 5',
        );

  /// Kode saham.
  final String ticker;

  /// Tanggal penutupan acuan.
  final DateTime tanggal;

  /// Bias (teks bebas; nilai yang mungkin belum diputuskan).
  final String? bias;

  /// Batas bawah zona entry.
  final double? zonaBawah;

  /// Batas atas zona entry.
  final double? zonaAtas;

  /// Stop loss.
  final double? sl;

  /// Target 1.
  final double? tp1;

  /// Target 2.
  final double? tp2;

  /// Keyakinan 1 sampai 5.
  final int? keyakinan;

  /// Dasar argumen per sumber.
  final List<String> argumen;

  /// Syarat batal.
  final String? syaratBatal;

  /// Hasil akhir, null bila belum ada.
  final HasilSwing? hasil;
}

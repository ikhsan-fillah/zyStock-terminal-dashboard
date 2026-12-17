/// Hasil analisa B yang ditahan: sudah lolos pemeriksaan di app (G14) tetapi
/// BELUM disimpan (17 Des 2026, analisa saham naik tinggi).
///
/// Dipakai alur batch: lima saham dianalisa, lalu pengguna memilih yang
/// disimpan. Aturan penyimpanan tidak berubah (rule b, pengecualian analisa
/// otomatis versi B): hanya hasil yang lolos validasi yang boleh disimpan, dan
/// penyimpanannya lewat jalan yang sama dengan analisa tunggal.
library;

import '../../../core/swing/analisa_b/validasi_hasil.dart';
import 'keadaan_analisa_b.dart';

/// Hasil satu analisa yang ditahan.
sealed class HasilTahanB {
  const HasilTahanB();
}

/// Lolos validasi, menunggu pilihan pengguna. Belum ada yang dikirim ke
/// database.
final class TahanLolos extends HasilTahanB {
  /// Membuat hasil tertahan.
  const TahanLolos({
    required this.ticker,
    required this.tanggal,
    required this.rencana,
    this.durasi = Duration.zero,
  });

  /// Kode saham.
  final String ticker;

  /// Tanggal acuan data (bar terakhir saham itu).
  final DateTime tanggal;

  /// Rencana yang lolos validasi (tick IDX, urutan SL < zona < TP1 < TP2, dst.).
  final RencanaAnalisaB rencana;

  /// Lama analisa sampai lolos validasi.
  final Duration durasi;
}

/// Tidak ada hasil untuk disimpan: gagal ([AnalisaBGagal]) atau ditolak
/// ([AnalisaBDitolak]: sudah ada, atau kuota penuh).
final class TahanTidakLolos extends HasilTahanB {
  /// Membuat hasil tanpa rencana.
  const TahanTidakLolos(this.keadaan);

  /// Keadaan asli dari alur analisa B.
  final KeadaanAnalisaB keadaan;
}

/// Dibatalkan pengguna (atau alur tidak bisa dimulai karena ada analisa lain).
/// Tidak ada yang disimpan.
final class TahanBatal extends HasilTahanB {
  /// Membuat hasil batal.
  const TahanBatal();
}

/// Kalimat permintaan analisa swing yang disalin pengguna ke Claude Code.
/// Aplikasi hanya menyalin kalimat; analisa dijalankan manual (PUTUSAN).
library;

import '../format/format_tanggal.dart';

/// Tempat hasil analisa disimpan, disebut di kalimat terakhir.
///
/// PERLU DICEK (Q7): templat dari kanvas menyebut `analysis_result`, tetapi
/// belum pasti benar bila skema (Q6) berubah. Sengaja satu konstanta agar
/// mudah diganti.
const String targetSimpanSwing = 'analysis_result';

/// Membangun kalimat permintaan (templat Lampiran C.7).
///
/// [tanggalPenutupan] adalah tanggal hari bursa terakhir DI DATA (bukan jam
/// komputer). [kode] dinormalkan ke huruf besar; pemanggil sebaiknya sudah
/// memvalidasinya dengan `validasiKode`.
String bangunKalimatPermintaan(
  String kode,
  DateTime tanggalPenutupan, {
  String targetSimpan = targetSimpanSwing,
}) {
  final k = kode.trim().toUpperCase();
  final tanggal = formatTanggal(tanggalPenutupan);
  return 'Analisa swing saham $k (IDX) dari data zyStock per penutupan '
      '$tanggal: harga Yahoo, skor ML model aktif, dan broker summary bila '
      'ada. Beri bias, zona entry, stop loss, TP1, TP2, tingkat keyakinan, '
      'dasar argumen per sumber, dan syarat batal. '
      'Simpan hasilnya ke $targetSimpan.';
}

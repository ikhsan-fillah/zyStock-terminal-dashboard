/// Menentukan hasil sebuah analisa swing dari bar harga sesudahnya.
/// Murni Dart.
///
/// **Seluruh definisi di sini adalah USULAN** (Q6, belum disetujui Ikhsan).
/// Di aplikasi hanya implementasi contoh yang memakainya; hasil nyata nanti
/// dicatat oleh sisi ML / Claude Code, bukan dihitung ulang di klien.
library;

import 'istilah_swing.dart';

/// Satu bar yang dibutuhkan evaluasi.
typedef BarSwing = ({double high, double low});

/// Jendela kedaluwarsa dalam hari bursa. USULAN (panduan P12 tugas 8).
const int jendelaHariBursaSwing = 10;

/// Hasil analisa dengan level [sl], [tp1], dan [tp2], dinilai dari [barSesudah]
/// (bar hari bursa SETELAH tanggal analisa, terlama dulu). Aturan USULAN:
///
/// - hanya [jendelaHariBursaSwing] bar pertama yang dihitung;
/// - SL tersentuh (low <= SL) sebelum TP1: [HasilSwing.cutLoss];
/// - bar yang menyentuh SL dan TP1 sekaligus dianggap kena SL (urutan di
///   dalam hari tidak diketahui, jadi diambil yang paling hati-hati);
/// - TP2 tersentuh (high >= TP2): [HasilSwing.tp2]. Setelah TP1 tersentuh,
///   SL tidak lagi dihitung;
/// - TP1 tersentuh tetapi TP2 tidak sampai jendela habis: [HasilSwing.tp1];
/// - jendela habis tanpa menyentuh apa pun: [HasilSwing.sideways];
/// - jendela belum habis dan belum ada hasil: [HasilSwing.berjalan].
///
/// Pengisian zona entry tidak diperiksa (dianggap terisi).
HasilSwing evaluasiHasil({
  required double sl,
  required double tp1,
  required double tp2,
  required List<BarSwing> barSesudah,
}) {
  var tp1Tersentuh = false;
  final n = barSesudah.length < jendelaHariBursaSwing
      ? barSesudah.length
      : jendelaHariBursaSwing;
  for (var i = 0; i < n; i++) {
    final b = barSesudah[i];
    if (!tp1Tersentuh && b.low <= sl) return HasilSwing.cutLoss;
    if (b.high >= tp2) return HasilSwing.tp2;
    if (b.high >= tp1) tp1Tersentuh = true;
  }
  if (barSesudah.length < jendelaHariBursaSwing) return HasilSwing.berjalan;
  return tp1Tersentuh ? HasilSwing.tp1 : HasilSwing.sideways;
}

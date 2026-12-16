/// Teks tampilan analisa otomatis versi B (artboard 3d). Murni Dart.
library;

import '../../../core/format/format_angka.dart';
import '../../../core/swing/analisa_b/konstanta_analisa_b.dart';
import '../../../core/swing/analisa_b/penyebab_gagal.dart';
import 'keadaan_analisa_b.dart';

/// Nama model untuk tampilan, mis. "Sonnet" (dari [modelAnalisaB]).
final String namaModelAnalisaB =
    modelAnalisaB[0].toUpperCase() + modelAnalisaB.substring(1);

/// Penghitung waktu "m:ss", mis. 14 detik menjadi "0:14".
String teksJamAnalisa(int detik) {
  final d = detik < 0 ? 0 : detik;
  return '${d ~/ 60}:${(d % 60).toString().padLeft(2, '0')}';
}

/// Lama proses, mis. "24 detik" atau "1 menit 5 detik".
String teksLamaAnalisa(Duration lama) {
  final d = lama.inSeconds;
  if (d < 60) return '$d detik';
  return '${d ~/ 60} menit ${d % 60} detik';
}

/// Perubahan level dari [lama] ke [baru] dengan ▲ ▼ dan tanda +/− (aturan f
/// dan g). Sama persis ditulis "◆ 0"; salah satu tidak ada menjadi "-"
/// (aturan d).
String teksSelisihAnalisa(num? lama, num? baru) {
  if (!adaNilai(lama) || !adaNilai(baru)) return teksKosong;
  final d = (baru! - lama!).toDouble();
  if (d == 0) return '◆ 0';
  final digit = d == d.roundToDouble() ? 0 : 2;
  return '${d > 0 ? '▲' : '▼'} ${formatTanda(d, digit)}';
}

/// Perubahan zona entry: kedua batas dibandingkan. Geseran yang sama besar
/// ditulis sekali; selain itu tiap batas ditulis sendiri.
String teksSelisihZona({
  num? lamaBawah,
  num? lamaAtas,
  num? baruBawah,
  num? baruAtas,
}) {
  final bawah = teksSelisihAnalisa(lamaBawah, baruBawah);
  final atas = teksSelisihAnalisa(lamaAtas, baruAtas);
  return bawah == atas ? bawah : 'bawah $bawah\natas $atas';
}

/// Kode saham pada [keadaan]; null bila keadaan siap.
String? tickerAnalisaB(KeadaanAnalisaB keadaan) => switch (keadaan) {
  AnalisaBSiap() => null,
  AnalisaBKonfirmasi(:final ticker) ||
  AnalisaBBerjalan(:final ticker) ||
  AnalisaBSelesai(:final ticker) ||
  AnalisaBGagal(:final ticker) ||
  AnalisaBDitolak(:final ticker) => ticker,
};

/// Teks tag pendek tiap penyebab gagal (aturan f: status terbaca dari teks).
String tagPenyebabAnalisa(PenyebabGagal penyebab) => switch (penyebab) {
  PenyebabGagal.tidakada => 'TIDAK DITEMUKAN',
  PenyebabGagal.login => 'BELUM MASUK',
  PenyebabGagal.kunci => 'DITAHAN',
  PenyebabGagal.langganan => 'BATAS LANGGANAN',
  PenyebabGagal.waktu => 'BATAS WAKTU',
  PenyebabGagal.periksa => 'DITOLAK',
  PenyebabGagal.basi => 'BASI',
};

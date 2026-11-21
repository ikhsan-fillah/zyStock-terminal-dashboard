/// Perhitungan risk:reward (R:R) untuk rencana swing.
library;

import '../format/format_angka.dart';

/// Hasil [hitungRR].
sealed class HasilRR {
  const HasilRR();
}

/// R:R berhasil dihitung.
final class RRValid extends HasilRR {
  /// Membuat hasil valid.
  const RRValid({
    required this.entry,
    required this.risiko,
    required this.rr1,
    required this.rr2,
  });

  /// Titik entry = tengah zona.
  final double entry;

  /// entry - stop loss (selalu > 0).
  final double risiko;

  /// (TP1 - entry) / risiko.
  final double rr1;

  /// (TP2 - entry) / risiko.
  final double rr2;

  /// Teks tampilan, mis. "1:1,5 / 1:2,5".
  String get teks => '1:${formatDesimal(rr1, 1)} / 1:${formatDesimal(rr2, 1)}';
}

/// R:R tidak bisa dihitung; [pesan] siap ditampilkan.
final class RRGalat extends HasilRR {
  /// Membuat hasil galat.
  const RRGalat(this.pesan);

  /// Pesan galat.
  final String pesan;
}

/// Pesan bila stop loss tidak di bawah entry.
const String pesanSlHarusDiBawahEntry = 'SL harus di bawah entry';

/// Menghitung R:R. entry = tengah zona ([zonaBawah] dan [zonaAtas]);
/// risiko = entry - [sl]; RR1 = ([tp1] - entry) / risiko; RR2 serupa dengan
/// [tp2]. Bila risiko <= 0 hasilnya [RRGalat] "SL harus di bawah entry".
/// Nilai yang tidak terhingga atau NaN juga menghasilkan galat.
HasilRR hitungRR({
  required double zonaBawah,
  required double zonaAtas,
  required double sl,
  required double tp1,
  required double tp2,
}) {
  final semua = [zonaBawah, zonaAtas, sl, tp1, tp2];
  if (semua.any((x) => !x.isFinite)) {
    return const RRGalat('Isi semua angka dengan benar');
  }
  final entry = (zonaBawah + zonaAtas) / 2;
  final risiko = entry - sl;
  if (risiko <= 0) return const RRGalat(pesanSlHarusDiBawahEntry);
  return RRValid(
    entry: entry,
    risiko: risiko,
    rr1: (tp1 - entry) / risiko,
    rr2: (tp2 - entry) / risiko,
  );
}

/// Rekam jejak live model: jumlah prediksi selesai, menang, persen, dan
/// interval Wilson 95%. Murni Dart.
library;

import '../swing/wilson.dart';

/// Di bawah jumlah ini rekam jejak ditandai "terlalu sedikit". USULAN
/// (belum diputuskan Ikhsan); angkanya sengaja tidak ditulis di teks lain.
const int ambangSampelKecil = 30;

/// Hasil rekam jejak.
class RekamJejak {
  /// Membuat rekam jejak dari [selesai] prediksi selesai dan [menang] menang.
  const RekamJejak({required this.selesai, required this.menang});

  /// Jumlah prediksi selesai (`outcome_win` tidak null).
  final int selesai;

  /// Jumlah yang menang (`outcome_win` true).
  final int menang;

  /// Apakah belum ada prediksi selesai (tampil "-", bukan 0%).
  bool get kosong => selesai == 0;

  /// Persen menang (0 sampai 100), null bila [kosong].
  double? get persen => kosong ? null : menang / selesai * 100;

  /// Interval Wilson 95% (pecahan 0 sampai 1), null bila [kosong].
  IntervalWilson? get interval => wilsonInterval(menang, selesai);

  /// Apakah jumlahnya di bawah [ambangSampelKecil].
  bool get terlaluSedikit => selesai < ambangSampelKecil;

  /// Apakah interval 95% mencakup [nilai] (pecahan, mis. 0,5).
  bool intervalMencakup(double nilai) {
    final i = interval;
    return i != null && i.bawah <= nilai && nilai <= i.atas;
  }
}

/// Menghitung rekam jejak dari [outcomeWin] tiap prediksi. Elemen null (belum
/// selesai) tidak dihitung. Definisi "menang" mengikuti kolom `outcome_win`
/// dari ML (arti persisnya: Q9, USULAN return bersih setelah biaya 0,4% > 0);
/// aplikasi tidak menghitung ulang.
RekamJejak hitungRekamJejak(Iterable<bool?> outcomeWin) {
  var selesai = 0;
  var menang = 0;
  for (final w in outcomeWin) {
    if (w == null) continue;
    selesai++;
    if (w) menang++;
  }
  return RekamJejak(selesai: selesai, menang: menang);
}

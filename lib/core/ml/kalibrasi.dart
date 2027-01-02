/// Kalibrasi skor ML: seberapa sering batas atas tersentuh pada tiap kelompok
/// skor (`prob_up`). Murni Dart, tanpa jaringan.
///
/// Ini evaluasi historis yang edukatif, bukan prediksi dan bukan saran
/// investasi. `prob_up` adalah peluang menyentuh batas ATAS lebih dulu, bukan
/// peluang naik; pembandingnya `base_rate` (sekitar 0,27), bukan 0,5.
library;

import '../swing/wilson.dart';
import 'rekam_jejak.dart';

/// Lebar satu bin skor. USULAN (belum diputuskan Ikhsan): 0,05, karena sebaran
/// skor model terkonsentrasi di sekitar `base_rate`.
const double lebarBinKalibrasi = 0.05;

/// Batas atas bin bertingkat. Di atas ini hanya ada satu bin terbuka. USULAN.
const double batasBinTerbuka = 0.5;

/// Jumlah bin bertingkat (0 sampai [batasBinTerbuka]); bin terakhir terbuka.
const int jumlahBinBertingkat = 10;

/// Satu pasangan masukan: skor model, hasil nyata, dan `base_rate` baris itu.
/// Semua boleh null (belum terisi); baris yang tidak lengkap tidak dipakai.
typedef PasanganKalibrasi = ({
  double? probUp,
  bool? tersentuhAtas,
  double? baseRate,
});

/// Satu kelompok skor.
class BinKalibrasi {
  /// Membuat bin.
  const BinKalibrasi({
    required this.indeks,
    required this.bawah,
    required this.atas,
    required this.n,
    required this.tersentuh,
    required this.rataProbUp,
  });

  /// Urutan bin, dari 0.
  final int indeks;

  /// Batas bawah skor (termasuk).
  final double bawah;

  /// Batas atas skor (tidak termasuk), atau null untuk bin terbuka (sampai 1).
  final double? atas;

  /// Jumlah baris yang dipakai di bin ini.
  final int n;

  /// Jumlah baris yang batas atasnya tersentuh.
  final int tersentuh;

  /// Rata-rata `prob_up` di bin, null bila bin kosong.
  final double? rataProbUp;

  /// Apakah bin terbuka (tanpa batas atas).
  bool get terbuka => atas == null;

  /// Apakah bin tanpa data (tampil "-", bukan 0).
  bool get kosong => n == 0;

  /// Proporsi tersentuh (pecahan 0 sampai 1), null bila [kosong].
  double? get proporsi => kosong ? null : tersentuh / n;

  /// Selang Wilson 95% (pecahan), null bila [kosong].
  IntervalWilson? get interval => wilsonInterval(tersentuh, n);

  /// Apakah jumlahnya di bawah [ambangSampelKecil].
  bool get terlaluSedikit => n < ambangSampelKecil;
}

/// Hasil kalibrasi seluruh bin beserta garis acuan.
class HasilKalibrasi {
  /// Membuat hasil.
  const HasilKalibrasi({
    required this.bin,
    required this.dipakai,
    required this.tidakDipakai,
    required this.tersentuh,
    required this.baseRateRata,
  });

  /// Bin berurutan menaik menurut skor.
  final List<BinKalibrasi> bin;

  /// Jumlah baris yang dipakai (skor sah dan hasil nyata terisi).
  final int dipakai;

  /// Jumlah baris dibuang (skor atau hasil null, atau skor di luar 0 sampai 1).
  final int tidakDipakai;

  /// Jumlah baris dipakai yang batas atasnya tersentuh.
  final int tersentuh;

  /// Rata-rata `base_rate` dari baris yang dipakai, null bila tidak ada.
  final double? baseRateRata;

  /// Apakah tidak ada baris yang dipakai.
  bool get kosong => dipakai == 0;

  /// Proporsi tersentuh keseluruhan (garis acuan), null bila [kosong].
  double? get proporsiKeseluruhan => kosong ? null : tersentuh / dipakai;

  /// Selang Wilson 95% keseluruhan, null bila [kosong].
  IntervalWilson? get intervalKeseluruhan => wilsonInterval(tersentuh, dipakai);

  /// Apakah jumlah baris dipakai di bawah [ambangSampelKecil]. Banner SAMPEL
  /// KECIL wajib tampil bila true.
  bool get terlaluSedikit => dipakai < ambangSampelKecil;
}

/// Indeks bin untuk [probUp] (0 sampai 1), atau null bila di luar jangkauan
/// atau bukan angka. Batas bin termasuk ke bin di atasnya (0,05 masuk bin 1,
/// 0,5 masuk bin terbuka). Galat pembulatan desimal diredam dengan toleransi
/// kecil supaya 0,15 tidak jatuh ke bin 2.
int? indeksBinKalibrasi(double probUp) {
  if (probUp.isNaN || probUp < 0 || probUp > 1) return null;
  final posisi = (probUp / lebarBinKalibrasi + 1e-9).floor();
  return posisi >= jumlahBinBertingkat ? jumlahBinBertingkat : posisi;
}

/// Menghitung kalibrasi dari [pasangan]. Baris dengan `prob_up` null atau di
/// luar 0 sampai 1, atau hasil nyata null, dibuang dan dihitung di
/// [HasilKalibrasi.tidakDipakai]. Selalu mengembalikan semua bin (yang kosong
/// berproporsi null).
HasilKalibrasi hitungKalibrasi(Iterable<PasanganKalibrasi> pasangan) {
  const jumlahBin = jumlahBinBertingkat + 1;
  final n = List<int>.filled(jumlahBin, 0);
  final tersentuh = List<int>.filled(jumlahBin, 0);
  final jumlahSkor = List<double>.filled(jumlahBin, 0);
  var tidakDipakai = 0;
  var totalBase = 0.0;
  var cacahBase = 0;

  for (final p in pasangan) {
    final skor = p.probUp;
    final hasil = p.tersentuhAtas;
    final i = (skor == null || hasil == null) ? null : indeksBinKalibrasi(skor);
    if (i == null) {
      tidakDipakai++;
      continue;
    }
    n[i]++;
    jumlahSkor[i] += skor!;
    if (hasil!) tersentuh[i]++;
    final base = p.baseRate;
    if (base != null && !base.isNaN) {
      totalBase += base;
      cacahBase++;
    }
  }

  final bin = [
    for (var i = 0; i < jumlahBin; i++)
      BinKalibrasi(
        indeks: i,
        bawah: i * lebarBinKalibrasi,
        atas: i < jumlahBinBertingkat ? (i + 1) * lebarBinKalibrasi : null,
        n: n[i],
        tersentuh: tersentuh[i],
        rataProbUp: n[i] == 0 ? null : jumlahSkor[i] / n[i],
      ),
  ];
  return HasilKalibrasi(
    bin: bin,
    dipakai: n.fold(0, (a, b) => a + b),
    tidakDipakai: tidakDipakai,
    tersentuh: tersentuh.fold(0, (a, b) => a + b),
    baseRateRata: cacahBase == 0 ? null : totalBase / cacahBase,
  );
}

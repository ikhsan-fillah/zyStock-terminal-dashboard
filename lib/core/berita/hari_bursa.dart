/// Penanggalan hari bursa untuk halaman Berita.
///
/// "Hari bursa" berarti Senin sampai Jumat yang bukan libur bursa. Kalender
/// libur BEI tercatat untuk 2026 saja (`libur_bursa.dart`, dari IDX); tahun
/// lain hanya melewati akhir pekan.
library;

import 'libur_bursa.dart';

/// Tanggal WIB (UTC+7) dari [waktu], sebagai tanggal UTC tanpa jam.
DateTime tanggalWib(DateTime waktu) {
  final w = waktu.toUtc().add(const Duration(hours: 7));
  return DateTime.utc(w.year, w.month, w.day);
}

/// Apakah [tanggal] hari bursa: Senin sampai Jumat dan bukan libur bursa.
bool hariKerja(DateTime tanggal) =>
    tanggal.weekday != DateTime.saturday &&
    tanggal.weekday != DateTime.sunday &&
    !liburBursa(tanggal);

/// Hari bursa terakhir pada atau sebelum [acuan] (tanggal UTC tanpa jam).
DateTime hariKerjaTerakhir(DateTime acuan) {
  var t = DateTime.utc(acuan.year, acuan.month, acuan.day);
  while (!hariKerja(t)) {
    t = t.subtract(const Duration(days: 1));
  }
  return t;
}

/// [n] hari kerja berakhir pada [acuan] (atau hari kerja terakhir sebelumnya),
/// urut naik. Kosong bila [n] kurang dari 1.
List<DateTime> hariBursaTerakhir(DateTime acuan, int n) {
  final hasil = <DateTime>[];
  var t = hariKerjaTerakhir(acuan);
  while (hasil.length < n) {
    hasil.add(t);
    t = hariKerjaTerakhir(t.subtract(const Duration(days: 1)));
  }
  return hasil.reversed.toList();
}

/// Selisih hari kerja dari [dari] ke [ke] (0 bila hari kerja yang sama atau
/// [ke] tidak lebih baru). Dipakai untuk "tertinggal N hari bursa".
int selisihHariBursa(DateTime dari, DateTime ke) {
  var t = hariKerjaTerakhir(dari);
  final akhir = hariKerjaTerakhir(ke);
  var n = 0;
  while (t.isBefore(akhir)) {
    t = t.add(const Duration(days: 1));
    if (hariKerja(t)) n++;
  }
  return n;
}

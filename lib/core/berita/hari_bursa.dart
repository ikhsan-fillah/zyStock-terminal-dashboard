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

/// Apakah data perlu diunduh ulang saat app dibuka lagi (REV5, 9 Des 2026).
///
/// Acuannya tanggal bursa dari SERVER ([refDate] = `ref_date` baris kesegaran
/// IHSG), bukan jam HP. Hari ini hari bursa: unduh (data bisa berubah).
/// Hari ini bukan hari bursa (akhir pekan, libur) dan [refDate] sudah sama
/// dengan hari bursa terakhir: TIDAK perlu, dan cache tidak disentuh. [refDate]
/// tertinggal atau belum diketahui: unduh, supaya tidak menahan data lama.
bool perluUnduhUlang({required DateTime sekarang, required DateTime? refDate}) {
  final hariIni = tanggalWib(sekarang);
  if (hariKerja(hariIni)) return true;
  if (refDate == null) return true;
  final terakhir = hariKerjaTerakhir(hariIni);
  final tanggal = DateTime.utc(refDate.year, refDate.month, refDate.day);
  return tanggal.isBefore(terakhir);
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

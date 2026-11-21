/// Perubahan harga dan format volume.
library;

import 'format_angka.dart';

/// Perubahan persen dari [sebelumnya] ke [tutup]: `(tutup - sebelumnya) /
/// sebelumnya * 100`. Null bila salah satunya kosong atau [sebelumnya] nol
/// (pembagian tidak bermakna; bukan 0).
double? hitungPerubahanPersen(num? tutup, num? sebelumnya) {
  if (!adaNilai(tutup) || !adaNilai(sebelumnya) || sebelumnya == 0) return null;
  return (tutup! - sebelumnya!) / sebelumnya * 100;
}

/// Membulatkan [x] ke [digit] angka desimal, dengan pembulatan yang sama
/// dengan pemformat angka. Dipakai supaya ARAH (▲ ▼ ◆) mengikuti angka yang
/// TAMPIL: -0,001 dengan 2 digit menjadi 0, jadi arahnya ◆, bukan ▼.
double? bulatkanUntukTampil(double? x, int digit) {
  if (!adaNilai(x)) return null;
  return double.parse(x!.toStringAsFixed(digit));
}

/// Volume dalam lot dari LEMBAR (1 lot = 100 lembar).
///
/// Q10 (PUTUSAN Ikhsan, 21 Nov 2026, aturan d): volume yang tercatat 0 ditulis
/// "0", juga untuk indeks; hanya null yang ditulis "-".
String formatVolumeLot(String kode, int? lembar) {
  final v = volumeBermakna(kode, lembar);
  return v == null ? teksKosong : formatLot(v);
}

/// Volume (LEMBAR) yang punya arti, atau null bila tidak ada data.
///
/// SATU-SATUNYA tempat aturan volume (Q10, PUTUSAN 21 Nov 2026): 0 adalah
/// nilai yang ada dan tetap 0, untuk saham maupun indeks; hanya null yang
/// menjadi null. Tampilan ([formatVolumeLot]) dan perhitungan (volume vs
/// rata-rata) sama-sama lewat fungsi ini.
int? volumeBermakna(String kode, int? lembar) => lembar;

/// Perubahan harga dan format volume.
library;

import '../idx/kode_saham.dart';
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

/// Volume dalam lot dari LEMBAR (1 lot = 100 lembar), dengan aturan indeks.
///
/// USULAN untuk Q10 (belum diputuskan Ikhsan): untuk indeks (kode berawalan
/// "^") volume 0 dianggap tidak ada data dan ditulis "-"; untuk saham 0 tetap
/// "0". Aturan ini sengaja ada di SATU fungsi ini.
String formatVolumeLot(String kode, int? lembar) {
  final v = volumeBermakna(kode, lembar);
  return v == null ? teksKosong : formatLot(v);
}

/// Volume (LEMBAR) yang punya arti, atau null bila dianggap tidak ada data.
///
/// SATU-SATUNYA tempat aturan Q10 (USULAN, belum diputuskan Ikhsan): untuk
/// indeks (kode berawalan "^") volume 0 berarti tidak ada data dan menjadi
/// null; untuk saham 0 tetap 0. Tampilan ([formatVolumeLot]) dan perhitungan
/// (volume vs rata-rata) sama-sama lewat fungsi ini.
int? volumeBermakna(String kode, int? lembar) {
  if (lembar == null) return null;
  if (isIndeks(kode) && lembar == 0) return null;
  return lembar;
}

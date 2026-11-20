/// Label sumbu tanggal chart. Murni Dart.
library;

import '../format/format_tanggal.dart';

/// Label tanggal pendek untuk sumbu: "17 Nov"; dengan [denganTahun] menjadi
/// "Nov 26" (dipakai bila jendela panjang dan tanggal tidak lagi unik).
String labelTanggalSumbu(DateTime tanggal, {bool denganTahun = false}) {
  final bulan = namaBulanSingkat(tanggal.month);
  if (!denganTahun) return '${tanggal.day} $bulan';
  final tahun = (tanggal.year % 100).toString().padLeft(2, '0');
  return '$bulan $tahun';
}

/// Indeks bar yang diberi label tanggal: [banyak] indeks berjarak sama dari 0
/// sampai [jumlah] - 1, tanpa duplikat. Kosong bila [jumlah] nol.
List<int> indeksLabelTanggal(int jumlah, int banyak) {
  if (jumlah <= 0 || banyak <= 0) return const [];
  if (jumlah == 1 || banyak == 1) return const [0];
  final hasil = <int>[];
  for (var k = 0; k < banyak; k++) {
    final i = (k * (jumlah - 1) / (banyak - 1)).round();
    if (hasil.isEmpty || hasil.last != i) hasil.add(i);
  }
  return hasil;
}

/// Broker flow: label tanggal, label ujung garis, dan penyebarannya (D2).
/// Murni Dart.
library;

import 'dart:math' as math;

/// Jarak vertikal minimal antarlabel ujung (piksel).
const double jarakLabelUjung = 13;

/// Indeks hari yang diberi label tanggal: tiap 2 hari bursa, dihitung mundur
/// dari hari terakhir sehingga hari terakhir selalu berlabel. Untuk 7 dan 15
/// hari sama dengan mulai dari hari pertama. Sampai 5 hari semua diberi label.
/// USULAN untuk jumlah genap dan hari sedikit.
List<int> indeksTanggalFlow(int jumlah) => [
  for (var i = 0; i < jumlah; i++)
    if (jumlah <= 5 || (jumlah - 1 - i).isEven) i,
];

/// Nilai terakhir yang ada pada garis kumulatif, beserta indeksnya.
({int indeks, double nilai})? titikAkhir(List<double?> kumulatif) {
  for (var i = kumulatif.length - 1; i >= 0; i--) {
    final v = kumulatif[i];
    if (v != null) return (indeks: i, nilai: v);
  }
  return null;
}

/// Label ujung garis, mis. `CC ▲` atau `RITEL ▼`. Tepat nol tanpa tanda (warna
/// bukan satu-satunya penanda, aturan f).
String labelUjung(String nama, double nilai) {
  final huruf = nama.toUpperCase();
  if (nilai > 0) return '$huruf ▲';
  if (nilai < 0) return '$huruf ▼';
  return huruf;
}

/// Menggeser posisi [y] label supaya berjarak minimal [jarak]: diurut dari
/// atas, yang bertabrakan didorong ke bawah. Bila melewati [batasBawah], tumpukan
/// didorong kembali ke atas (USULAN). Hasil seurut dengan masukan.
List<double> sebarLabel(
  List<double> y, {
  double jarak = jarakLabelUjung,
  double? batasBawah,
}) {
  final urut = [for (var i = 0; i < y.length; i++) i]
    ..sort((a, b) {
      final c = y[a].compareTo(y[b]);
      return c != 0 ? c : a.compareTo(b);
    });
  final hasil = [...y];
  for (var k = 1; k < urut.length; k++) {
    hasil[urut[k]] = math.max(hasil[urut[k]], hasil[urut[k - 1]] + jarak);
  }
  if (batasBawah != null) {
    var batas = batasBawah;
    for (final i in urut.reversed) {
      hasil[i] = math.min(hasil[i], batas);
      batas = hasil[i] - jarak;
    }
  }
  return hasil;
}

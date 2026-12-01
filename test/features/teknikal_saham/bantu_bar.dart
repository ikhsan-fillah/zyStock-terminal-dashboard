/// Pembuat deret harga buatan tangan untuk tes "Teknikal saham".
library;

import 'package:zystock/data/models/price_bar.dart';
import 'package:zystock/features/teknikal_saham/domain/model_hasil.dart';

/// Satu bar ke-[i]; high dan low bawaan mengikuti open dan close.
PriceBar bar(
  int i,
  double close, {
  double? open,
  double? high,
  double? low,
  int? volume = 1000,
}) {
  final buka = open ?? close;
  return PriceBar(
    ticker: 'UJI',
    tradeDate: DateTime.utc(2026, 1, 1).add(Duration(days: i)),
    open: buka,
    high: high ?? (buka > close ? buka : close),
    low: low ?? (buka < close ? buka : close),
    close: close,
    volume: volume,
  );
}

/// Bar dari daftar penutupan (open = high = low = close).
List<PriceBar> dariTutup(Iterable<double> tutup) =>
    [for (final (i, c) in tutup.indexed) bar(i, c)];

/// Penutupan yang menghubungkan titik (indeks, harga) dengan garis lurus.
List<double> zigzag(List<(int, double)> titik) {
  final hasil = <double>[titik.first.$2];
  for (var t = 1; t < titik.length; t++) {
    final (i0, h0) = titik[t - 1];
    final (i1, h1) = titik[t];
    for (var i = i0 + 1; i <= i1; i++) {
      hasil.add(i == i1 ? h1 : h0 + (h1 - h0) * (i - i0) / (i1 - i0));
    }
  }
  return hasil;
}

/// Nilai baris [kunci] pada kondisi.
Ukuran ukuran(KondisiTerdeteksi k, KunciUkuran kunci) =>
    k.ukuran.singleWhere((u) => u.kunci == kunci);

/// Jenis semua kondisi hasil [Cocok].
List<JenisKondisi> jenisDari(HasilKategori h) =>
    [for (final k in (h as Cocok).kondisi) k.jenis];

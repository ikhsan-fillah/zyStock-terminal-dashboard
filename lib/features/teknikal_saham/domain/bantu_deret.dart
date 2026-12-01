/// Pembantu kecil atas deret harga dan indikator. Dart murni.
///
/// Semua fungsi kategori menerima bar ber-OHLC LENGKAP ([PriceBar.lengkap]),
/// terlama dulu; penyaringan dilakukan penyusun hasil.
library;

import '../../../data/models/price_bar.dart';

/// Selisih sekecil ini dianggap nol (sisa pembulatan titik mengambang).
const double toleransiNol = 1e-9;

List<double> tutupDari(List<PriceBar> bar) => [for (final b in bar) b.close!];

List<double> tinggiDari(List<PriceBar> bar) => [for (final b in bar) b.high!];

List<double> rendahDari(List<PriceBar> bar) => [for (final b in bar) b.low!];

/// -1, 0, atau 1 dengan [toleransiNol].
int tanda(double x) => x.abs() <= toleransiNol ? 0 : (x > 0 ? 1 : -1);

/// (nilai - dasar) / dasar dalam persen; null bila [dasar] nol.
double? selisihPersen(double nilai, double dasar) =>
    dasar == 0 ? null : (nilai - dasar) / dasar * 100;

/// Persilangan deret [a] terhadap [b] yang paling baru dalam [jendela] bar
/// terakhir. Persilangan terjadi di bar tempat tanda (a - b) berlawanan dengan
/// tanda bukan nol sebelumnya, jadi sekadar menyentuh lalu kembali tidak
/// dihitung. Null bila tidak ada.
({int barLalu, bool keAtas})? persilanganTerakhir(
  List<double?> a,
  List<double?> b,
  int jendela,
) {
  int? tandaDi(int i) {
    final x = a[i], y = b[i];
    return x == null || y == null ? null : tanda(x - y);
  }

  final akhir = a.length - 1;
  for (var i = akhir; i > akhir - jendela && i > 0; i--) {
    final s = tandaDi(i);
    if (s == null || s == 0) continue;
    var j = i - 1;
    while (j >= 0 && tandaDi(j) == 0) {
      j--;
    }
    final sebelumnya = j < 0 ? null : tandaDi(j);
    if (sebelumnya != null && sebelumnya != s) {
      return (barLalu: akhir - i, keAtas: s > 0);
    }
  }
  return null;
}

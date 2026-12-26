/// Garis putus-putus yang polanya melekat pada data, bukan pada awal garis,
/// supaya tidak merayap saat chart digeser (TT4). Dart murni.
library;

import 'dart:math' as math;

/// Titik garis di layar.
typedef TitikGaris = ({double x, double y});

/// Satu potongan lurus yang digambar.
typedef PotonganGaris = ({double x1, double y1, double x2, double y2});

/// Memotong polyline [titik] (x menaik) menjadi potongan putus-putus. [asalX]
/// adalah koordinat data milik x = 0 di layar.
List<PotonganGaris> potonganPutus(
  List<TitikGaris> titik, {
  required double asalX,
  double isi = 6,
  double jeda = 5,
}) {
  final daur = isi + jeda;
  final hasil = <PotonganGaris>[];
  for (var i = 1; i < titik.length; i++) {
    final a = titik[i - 1], b = titik[i];
    if (b.x <= a.x) continue;
    double y(double x) => a.y + (b.y - a.y) * (x - a.x) / (b.x - a.x);
    var mulai = ((a.x + asalX) / daur).floorToDouble() * daur - asalX;
    for (; mulai < b.x; mulai += daur) {
      final x1 = math.max(mulai, a.x), x2 = math.min(mulai + isi, b.x);
      if (x2 - x1 > 1e-6) hasil.add((x1: x1, y1: y(x1), x2: x2, y2: y(x2)));
    }
  }
  return hasil;
}

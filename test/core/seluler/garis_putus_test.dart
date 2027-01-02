import 'package:flutter_test/flutter_test.dart';
import 'package:zystock/core/seluler/garis_putus.dart';

/// Potongan dalam koordinat data (x + asal), dibulatkan supaya bisa dibanding.
List<(int, int)> _diData(List<PotonganGaris> p, double asal) => [
  for (final s in p)
    (((s.x1 + asal) * 100).round(), ((s.x2 + asal) * 100).round()),
];

void main() {
  test('garis datar: isi 6, jeda 5 (TT4)', () {
    final p = potonganPutus([(x: 0, y: 1), (x: 22, y: 1)], asalX: 0);
    expect(_diData(p, 0), [(0, 600), (1100, 1700)]);
  });

  test('pola mengikuti koordinat data, bukan awal garis', () {
    final p = potonganPutus([(x: 0, y: 1), (x: 22, y: 1)], asalX: 3);
    expect(_diData(p, 0), [(0, 300), (800, 1400), (1900, 2200)]);
  });

  test('chart digeser satu bar: potongan tidak bergeser dari datanya', () {
    final semua = [for (var i = 0; i <= 8; i++) (x: i * 7.0, y: i.toDouble())];
    final geser = [for (final t in semua.skip(1)) (x: t.x - 7, y: t.y)];

    final a = _diData(potonganPutus(semua, asalX: 0), 0);
    final b = _diData(potonganPutus(geser, asalX: 7), 7);

    expect(b, [
      for (final (x1, x2) in a)
        if (x2 > 700) (x1 < 700 ? 700 : x1, x2),
    ]);
  });

  test('garis miring: ujung potongan diinterpolasi', () {
    final p = potonganPutus([(x: 0, y: 0), (x: 10, y: 20)], asalX: 0);
    expect(p.single, (x1: 0.0, y1: 0.0, x2: 6.0, y2: 12.0));
  });

  test('kurang dari dua titik tidak menghasilkan potongan', () {
    expect(potonganPutus([(x: 0, y: 0)], asalX: 0), isEmpty);
  });
}

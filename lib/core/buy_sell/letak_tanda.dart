/// Letak kotak tanda di area harga (BS5): di bawah candle untuk BUY, di atas
/// untuk SELL, tidak saling menimpa bila masih ada tempat, dan tidak keluar
/// area. Murni Dart.
library;

import 'dart:math' as math;

/// Kotak dalam koordinat kanvas.
typedef Kotak = ({double kiri, double atas, double lebar, double tinggi});

/// Jangkar satu tanda: [x] tengah candle, [y] ujung candle (low atau high).
typedef JangkarTanda = ({double x, double y, bool diAtas, double lebar});

const double tinggiKotakTanda = 18;
const double _jarak = 8;

bool _timpa(Kotak a, Kotak b) =>
    a.kiri < b.kiri + b.lebar &&
    b.kiri < a.kiri + a.lebar &&
    a.atas < b.atas + b.tinggi &&
    b.atas < a.atas + a.tinggi;

/// [candle] = kotak candle yang terlihat (tidak ditimpa bila bisa). Urutan
/// hasil sama dengan [jangkar].
List<Kotak> letakTanda(
  List<JangkarTanda> jangkar, {
  required double lebarArea,
  required double atasArea,
  required double bawahArea,
  List<Kotak> candle = const [],
}) {
  final hasil = <Kotak>[];
  for (final j in jangkar) {
    final kiri = (j.x - j.lebar / 2)
        .clamp(0.0, math.max(0.0, lebarArea - j.lebar))
        .toDouble();
    Kotak di(double atas) => (
      kiri: kiri,
      atas: atas
          .clamp(atasArea, math.max(atasArea, bawahArea - tinggiKotakTanda))
          .toDouble(),
      lebar: j.lebar,
      tinggi: tinggiKotakTanda,
    );
    Kotak? pilihan;
    Kotak? tanpaTanda;
    // Sisi yang benar dulu, makin jauh; lalu sisi sebaliknya.
    for (final arah in [j.diAtas ? -1 : 1, j.diAtas ? 1 : -1]) {
      final awal = arah < 0 ? j.y - _jarak - tinggiKotakTanda : j.y + _jarak;
      for (var n = 0; n < 8 && pilihan == null; n++) {
        final k = di(awal + arah * n * (tinggiKotakTanda + 2));
        if (hasil.any((h) => _timpa(h, k))) continue;
        tanpaTanda ??= k;
        if (!candle.any((c) => _timpa(c, k))) pilihan = k;
      }
      if (pilihan != null) break;
    }
    hasil.add(
      pilihan ??
          tanpaTanda ??
          di(j.diAtas ? j.y - _jarak - tinggiKotakTanda : j.y + _jarak),
    );
  }
  return hasil;
}

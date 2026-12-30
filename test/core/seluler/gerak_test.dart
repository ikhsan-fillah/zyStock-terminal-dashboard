import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:zystock/core/seluler/gerak.dart';

const _contoh = 'docs/2026-12-25/hp-gerak-chat/contoh/gerak.json';

void main() {
  test('karet cocok dengan contoh/gerak.json (GD4)', () {
    final isi = jsonDecode(File(_contoh).readAsStringSync()) as Map;
    final daftar = isi['karet'] as List;
    expect(daftar, isNotEmpty);
    for (final b in daftar.cast<Map<String, dynamic>>()) {
      expect(
        karet((b['d'] as num).toDouble(), (b['m'] as num).toDouble()),
        closeTo(b['hasil'] as num, 0.01),
        reason: '$b',
      );
    }
  });

  test('jepit menahan nilai di dalam batas', () {
    expect(jepit(-1, 0, 10), 0);
    expect(jepit(4, 0, 10), 4);
    expect(jepit(11, 0, 10), 10);
  });

  test('antara menghitung titik di antara dua nilai', () {
    expect(antara(10, 20, 0), 10);
    expect(antara(10, 20, 0.5), 15);
    expect(antara(10, 20, 1), 20);
  });

  group('lewatAmbang (LB3: jarak ATAU kecepatan, harus lebih dari)', () {
    bool uji(double jarak, double kecepatan) => lewatAmbang(
      jarak: jarak,
      ambangJarak: 35,
      kecepatan: kecepatan,
      ambangKecepatan: 700,
    );

    test('tepat di ambang belum lewat', () => expect(uji(35, 700), isFalse));
    test('jarak saja cukup', () => expect(uji(36, 0), isTrue));
    test('kecepatan saja cukup', () => expect(uji(0, 701), isTrue));
    test('arah berlawanan tidak dihitung', () {
      expect(uji(-100, -2000), isFalse);
    });
  });
}

import 'dart:math' as math;

import 'package:flutter_test/flutter_test.dart';
import 'package:zystock/features/teknikal/logika_teknikal.dart';
import 'package:zystock/features/teknikal/model_contoh.dart';

void main() {
  group('persilangan', () {
    final a = <double?>[1, 3, 2, 2, 4, null, 1, 5];
    final b = <double?>[2, 2, 2, 3, 3, 3, 3, 3];

    test('ke atas: a[i-1] <= b[i-1] dan a[i] > b[i]', () {
      expect(persilangan(a, b, ArahLingkaran.atas), [1, 4, 7]);
    });

    test('ke bawah: a[i-1] >= b[i-1] dan a[i] < b[i]', () {
      // i=3: a2=2>=b2=2, a3=2<b3=3. Pasangan yang memuat null dilewati (i 5, 6).
      expect(persilangan(a, b, ArahLingkaran.bawah), [3]);
    });

    test('semua arah dan rentang indeks', () {
      expect(persilangan(a, b, ArahLingkaran.semua), [1, 3, 4, 7]);
      expect(persilangan(a, b, ArahLingkaran.semua, dari: 2, sampai: 4), [
        3,
        4,
      ]);
    });

    test('deret yang tidak pernah bertemu tidak punya persilangan', () {
      expect(persilangan([1, 1, 1], [2, 2, 2], ArahLingkaran.semua), isEmpty);
    });

    test('panjang berbeda ditolak', () {
      expect(
        () => persilangan([1], [1, 2], ArahLingkaran.atas),
        throwsArgumentError,
      );
    });
  });

  group('skala', () {
    test('SkalaY memetakan maks ke atas dan min ke bawah', () {
      final s = SkalaY(min: 0, maks: 100, atas: 10, tinggi: 50);
      expect(s.y(100), 10);
      expect(s.y(0), 60);
      expect(s.y(50), 35);
    });

    test('SkalaY rentang datar tidak membagi nol', () {
      final s = SkalaY(min: 5, maks: 5, atas: 0, tinggi: 10);
      expect(s.y(5), 5);
    });

    test('SkalaX: slot, badan, dan pusat bar', () {
      const s = SkalaX(lebar: 208, jumlahBar: 100);
      expect(s.slot, 2);
      expect(s.lebarBadan, closeTo(1.6, 1e-9)); // 2 × 0,62 = 1,24 < 1,6
      expect(s.x(0), 5);
      expect(s.x(99), 203);
      const lebar = SkalaX(lebar: 408, jumlahBar: 100);
      expect(lebar.lebarBadan, closeTo(2.48, 1e-9));
    });

    test('SkalaHargaLog: tengahLog di tengah, satu skalaLog = tinggi', () {
      const s = SkalaHargaLog(
        skalaLog: 0.2,
        tengahLog: 4.6,
        atas: 10,
        tinggi: 170,
      );
      expect(s.y(math.exp(4.6)), closeTo(10 + 85, 1e-9));
      expect(s.y(math.exp(4.7)), closeTo(10, 1e-9));
      expect(s.y(math.exp(4.5)), closeTo(180, 1e-9));
      // Persen gerak sama = jarak piksel sama, di harga berapa pun.
      expect(s.y(100) - s.y(110), closeTo(s.y(1000) - s.y(1100), 1e-9));
    });

    test('tertinggi dan terendah sekitar bar i±4, dijepit di tepi', () {
      final bar = [
        for (var i = 0; i < 12; i++) BarContoh(10, 10.0 + i, 10.0 - i, 10, 1),
      ];
      expect(tertinggiSekitar(bar, 0), 14);
      expect(tertinggiSekitar(bar, 11), 21);
      expect(terendahSekitar(bar, 5), 1);
    });

    test('maksSimetris = 1,1 × nilai mutlak terbesar, null dilewati', () {
      expect(
        maksSimetris([
          [null, 1, -2],
          [0.5, null],
        ]),
        closeTo(2.2, 1e-9),
      );
      expect(
        maksSimetris([
          [null],
        ]),
        greaterThan(0),
      );
    });
  });
}

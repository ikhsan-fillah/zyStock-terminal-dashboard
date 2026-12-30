import 'package:flutter_test/flutter_test.dart';
import 'package:zystock/core/chart/nada_histogram.dart';

void main() {
  group('WI4 nada batang histogram', () {
    test('membesar menjadi kuat, ke atas dan ke bawah', () {
      expect(nadaHistogram(3, 2), NadaHistogram.naikKuat);
      expect(nadaHistogram(-3, -2), NadaHistogram.turunKuat);
    });

    test('mengecil menjadi pudar', () {
      expect(nadaHistogram(1, 2), NadaHistogram.naikPudar);
      expect(nadaHistogram(-1, -2), NadaHistogram.turunPudar);
    });

    test('berganti tanda ke dua arah menjadi kuat', () {
      expect(nadaHistogram(0.5, -2), NadaHistogram.naikKuat);
      expect(nadaHistogram(-0.5, 2), NadaHistogram.turunKuat);
    });

    test('nilai sama persis dengan sebelumnya dihitung pudar', () {
      expect(nadaHistogram(2, 2), NadaHistogram.naikPudar);
      expect(nadaHistogram(-2, -2), NadaHistogram.turunPudar);
    });

    test('nol termasuk sisi atas', () {
      expect(nadaHistogram(0, -1), NadaHistogram.naikKuat);
      expect(nadaHistogram(0, 1), NadaHistogram.naikPudar);
      expect(nadaHistogram(0, 0), NadaHistogram.naikPudar);
    });

    test('tanpa nilai sebelumnya memakai kuat', () {
      expect(nadaHistogram(1, null), NadaHistogram.naikKuat);
      expect(nadaHistogram(-1, null), NadaHistogram.turunKuat);
    });
  });
}

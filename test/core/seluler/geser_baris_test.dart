/// G15 (GB1): rumus geser baris.
library;

import 'package:flutter_test/flutter_test.dart';
import 'package:zystock/core/seluler/geser_baris.dart';

void main() {
  test('ambang 42% lebar atau jentikan lebih dari 900 px per detik', () {
    expect(geserJadi(-0.41 * 360, 360, 0), isFalse);
    expect(geserJadi(-0.43 * 360, 360, 0), isTrue);
    expect(geserJadi(-40, 360, -950), isTrue);
    expect(geserJadi(-40, 360, -850), isFalse);
    // Jentikan ke kanan tidak pernah jadi.
    expect(geserJadi(-40, 360, 950), isFalse);
  });

  test('ke kiri bebas, ke kanan karet 30', () {
    expect(posisiGeser(-200), -200);
    expect(posisiGeser(10), greaterThan(0));
    expect(posisiGeser(1000), lessThan(30));
  });

  test('label di belakang tumbuh sampai 110 px', () {
    expect(tampilanGeser(0), (skala: 0.7, opasitas: 0.0));
    expect(tampilanGeser(-55), (skala: 0.85, opasitas: 0.5));
    expect(tampilanGeser(-300), (skala: 1.0, opasitas: 1.0));
    expect(tampilanGeser(20), (skala: 0.7, opasitas: 0.0));
  });
}

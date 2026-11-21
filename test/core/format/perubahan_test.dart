import 'package:flutter_test/flutter_test.dart';
import 'package:zystock/core/format/perubahan.dart';

void main() {
  group('hitungPerubahanPersen', () {
    test('naik, turun, nol', () {
      expect(hitungPerubahanPersen(110, 100), closeTo(10, 1e-12));
      expect(hitungPerubahanPersen(90, 100), closeTo(-10, 1e-12));
      expect(hitungPerubahanPersen(100, 100), 0);
    });

    test('nol sungguhan tetap 0, bukan null', () {
      expect(hitungPerubahanPersen(100, 100), isNotNull);
    });

    test('data kosong, NaN, atau pembagi 0 menjadi null (bukan 0)', () {
      expect(hitungPerubahanPersen(null, 100), isNull);
      expect(hitungPerubahanPersen(100, null), isNull);
      expect(hitungPerubahanPersen(double.nan, 100), isNull);
      expect(hitungPerubahanPersen(100, double.infinity), isNull);
      expect(hitungPerubahanPersen(100, 0), isNull);
    });
  });

  group('bulatkanUntukTampil (arah mengikuti angka yang tampil)', () {
    test('-0,001 dengan 2 digit menjadi 0', () {
      final x = bulatkanUntukTampil(-0.001, 2)!;
      expect(x == 0, isTrue);
    });

    test('0,004 menjadi 0; 0,006 menjadi 0,01', () {
      expect(bulatkanUntukTampil(0.004, 2), 0);
      expect(bulatkanUntukTampil(0.006, 2), 0.01);
    });

    test('null dan NaN tetap null', () {
      expect(bulatkanUntukTampil(null, 2), isNull);
      expect(bulatkanUntukTampil(double.nan, 2), isNull);
    });
  });

  group('formatVolumeLot (PUTUSAN Q10, 21 Nov 2026)', () {
    test('saham: 0 tetap "0"', () {
      expect(formatVolumeLot('BBCA', 0), '0');
    });

    test('indeks: volume 0 yang tercatat tetap "0"', () {
      expect(formatVolumeLot('^JKSE', 0), '0');
    });

    test('indeks dengan volume nyata tetap tampil', () {
      expect(formatVolumeLot('^JKSE', 1234500), '12.345');
    });

    test('null menjadi "-" untuk saham dan indeks', () {
      expect(formatVolumeLot('BBCA', null), '-');
      expect(formatVolumeLot('^JKSE', null), '-');
    });

    test('lembar menjadi lot (dibulatkan ke bawah)', () {
      expect(formatVolumeLot('BBCA', 1234599), '12.345');
    });
  });
}

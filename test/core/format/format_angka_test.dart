import 'package:flutter_test/flutter_test.dart';
import 'package:zystock/core/format/format_angka.dart';

void main() {
  group('adaNilai', () {
    test('null, NaN, tak hingga = tidak ada nilai', () {
      expect(adaNilai(null), isFalse);
      expect(adaNilai(double.nan), isFalse);
      expect(adaNilai(double.infinity), isFalse);
      expect(adaNilai(double.negativeInfinity), isFalse);
    });

    test('0 sungguhan ADA nilai', () {
      expect(adaNilai(0), isTrue);
      expect(adaNilai(0.0), isTrue);
      expect(adaNilai(-0.0), isTrue);
      expect(adaNilai(1.5), isTrue);
    });
  });

  // Uji pembeda null vs 0 vs NaN untuk SETIAP pemformat (aturan d).
  group('0 tetap angka, null/NaN/tak hingga menjadi "-"', () {
    final pemformat = <String, ({String Function(num?) f, String nol})>{
      'formatInt': (f: formatInt, nol: '0'),
      'formatDesimal(2)': (f: (x) => formatDesimal(x, 2), nol: '0,00'),
      'formatTanda(2)': (f: (x) => formatTanda(x, 2), nol: '0,00'),
      'formatPersen(2)': (f: (x) => formatPersen(x, 2), nol: '0,00%'),
      'formatHarga': (f: formatHarga, nol: '0'),
      'formatHargaKode saham': (f: (x) => formatHargaKode('BBCA', x), nol: '0'),
      'formatHargaKode indeks': (
        f: (x) => formatHargaKode('^JKSE', x),
        nol: '0,00'
      ),
      'formatLot': (f: formatLot, nol: '0'),
    };

    pemformat.forEach((nama, p) {
      test(nama, () {
        expect(p.f(null), '-', reason: 'null');
        expect(p.f(double.nan), '-', reason: 'NaN');
        expect(p.f(double.infinity), '-', reason: 'infinity');
        expect(p.f(double.negativeInfinity), '-', reason: '-infinity');
        expect(p.f(0), p.nol, reason: '0 sungguhan');
        expect(p.f(0.0), p.nol, reason: '0.0 sungguhan');
        expect(p.f(0), isNot('-'));
      });
    });
  });

  group('formatInt', () {
    test('titik ribuan', () {
      expect(formatInt(999), '999');
      expect(formatInt(1000), '1.000');
      expect(formatInt(1234567), '1.234.567');
      expect(formatInt(1000000000), '1.000.000.000');
    });

    test('minus sebenarnya U+2212, bukan tanda hubung', () {
      final teks = formatInt(-1234);
      expect(teks, '−1.234');
      expect(teks.contains('-'), isFalse);
    });

    test('pecahan dibulatkan', () {
      expect(formatInt(12.4), '12');
      expect(formatInt(12.6), '13');
    });
  });

  group('formatDesimal', () {
    test('koma desimal dan titik ribuan', () {
      expect(formatDesimal(1234.5, 2), '1.234,50');
      expect(formatDesimal(0.5, 1), '0,5');
      expect(formatDesimal(1234567.891, 1), '1.234.567,9');
    });

    test('0 digit tidak menampilkan koma', () {
      expect(formatDesimal(1234.4, 0), '1.234');
    });

    test('minus U+2212', () {
      expect(formatDesimal(-1234.567, 1), '−1.234,6');
    });

    test('angka kecil negatif yang membulat ke nol tidak diberi minus', () {
      expect(formatDesimal(-0.001, 2), '0,00');
      expect(formatDesimal(-0.0, 2), '0,00');
    });
  });

  group('formatTanda', () {
    test('plus untuk positif, minus untuk negatif', () {
      expect(formatTanda(1.5, 2), '+1,50');
      expect(formatTanda(-1.5, 2), '−1,50');
      expect(formatTanda(1234.5, 1), '+1.234,5');
    });

    test('nol tanpa tanda, termasuk yang membulat ke nol', () {
      expect(formatTanda(0, 2), '0,00');
      expect(formatTanda(0.004, 2), '0,00');
      expect(formatTanda(-0.004, 2), '0,00');
    });
  });

  group('formatPersen', () {
    test('satuan persen, bertanda', () {
      expect(formatPersen(1.25, 2), '+1,25%');
      expect(formatPersen(-0.8, 2), '−0,80%');
      expect(formatPersen(0, 1), '0,0%');
    });
  });

  group('formatHarga dan formatHargaKode', () {
    test('saham bilangan bulat', () {
      expect(formatHarga(9875), '9.875');
      expect(formatHargaKode('BBCA', 9875), '9.875');
    });

    test('indeks 2 desimal', () {
      expect(formatHargaKode('^JKSE', 7123.456), '7.123,46');
    });
  });

  group('formatLot (dari LEMBAR)', () {
    test('1 lot = 100 lembar, dibulatkan ke bawah', () {
      expect(formatLot(100), '1');
      expect(formatLot(1234599), '12.345');
      expect(formatLot(1234500), '12.345');
    });

    test('kurang dari 1 lot tetap "0" (0 sungguhan, bukan data kosong)', () {
      expect(formatLot(99), '0');
      expect(formatLot(0), '0');
    });
  });
}

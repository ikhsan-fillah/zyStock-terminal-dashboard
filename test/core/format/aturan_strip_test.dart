import 'package:flutter_test/flutter_test.dart';
import 'package:zystock/core/format/format_angka.dart';
import 'package:zystock/core/format/perubahan.dart';

/// Uji pusat aturan "-" (CLAUDE.md aturan d): data yang tidak ada (null, NaN,
/// tak hingga) ditulis "-", dan 0 sungguhan tetap "0". Satu tempat yang
/// menjalankan semua pemformat angka.
void main() {
  final pemformat = <String, String Function(num?)>{
    'formatInt': formatInt,
    'formatDesimal(2)': (x) => formatDesimal(x, 2),
    'formatTanda(2)': (x) => formatTanda(x, 2),
    'formatPersen(2)': (x) => formatPersen(x, 2),
    'formatHarga': formatHarga,
    'formatHargaKode saham': (x) => formatHargaKode('BBCA', x),
    'formatHargaKode indeks': (x) => formatHargaKode('^JKSE', x),
    'formatLot': formatLot,
  };

  group('tidak ada data menjadi "-"', () {
    pemformat.forEach((nama, f) {
      for (final (label, nilai) in <(String, num?)>[
        ('null', null),
        ('NaN', double.nan),
        ('+tak hingga', double.infinity),
        ('-tak hingga', double.negativeInfinity),
      ]) {
        test('$nama dengan $label', () => expect(f(nilai), teksKosong));
      }
    });
    test('formatVolumeLot null', () {
      expect(formatVolumeLot('BBCA', null), teksKosong);
      expect(formatVolumeLot('^JKSE', null), teksKosong);
    });
  });

  group('nol sungguhan tetap angka, bukan "-"', () {
    pemformat.forEach((nama, f) {
      test('$nama dengan 0', () {
        final h = f(0);
        expect(h, isNot(teksKosong));
        expect(h, contains('0'));
      });
    });
    test('formatVolumeLot 0', () {
      expect(formatVolumeLot('BBCA', 0), '0');
      expect(formatVolumeLot('^JKSE', 0), '0');
    });
  });

  group('angka biasa', () {
    test('format Indonesia: titik ribuan, koma desimal, minus U+2212', () {
      expect(formatInt(1234567), '1.234.567');
      expect(formatDesimal(1234.5, 2), '1.234,50');
      expect(formatDesimal(-1234.5, 2), '−1.234,50');
      expect(formatTanda(1.5, 2), startsWith('+'));
      expect(formatTanda(-1.5, 2), startsWith('−'));
    });
  });
}

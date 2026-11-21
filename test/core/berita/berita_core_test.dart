import 'package:flutter_test/flutter_test.dart';
import 'package:zystock/core/berita/hari_bursa.dart';
import 'package:zystock/core/berita/tautan_aman.dart';

void main() {
  group('uriAman: hanya http dan https', () {
    test('http dan https lolos', () {
      expect(uriAman('https://contoh.invalid/a?b=1'), isNotNull);
      expect(uriAman('http://contoh.invalid/a'), isNotNull);
      expect(uriAman('  HTTPS://contoh.invalid/a  '), isNotNull);
    });

    test('skema lain ditolak', () {
      for (final u in [
        'javascript:alert(1)',
        'file:///C:/Windows/system.ini',
        'data:text/html,<b>x</b>',
        'ftp://contoh.invalid/a',
        'mailto:a@b.c',
        'contoh.invalid/tanpa-skema',
        '//contoh.invalid/a',
        'https://',
        '',
        '   ',
      ]) {
        expect(uriAman(u), isNull, reason: u);
      }
      expect(uriAman(null), isNull);
    });
  });

  group('hari bursa (Senin sampai Jumat)', () {
    test('tanggalWib: 17:30 UTC sudah hari berikutnya di WIB', () {
      expect(tanggalWib(DateTime.utc(2026, 11, 17, 17, 30)),
          DateTime.utc(2026, 11, 18));
      expect(tanggalWib(DateTime.utc(2026, 11, 17, 16, 59)),
          DateTime.utc(2026, 11, 17));
    });

    test('hariBursaTerakhir melewati akhir pekan', () {
      // 17 Nov 2026 = Selasa.
      expect(hariBursaTerakhir(DateTime.utc(2026, 11, 17), 3), [
        DateTime.utc(2026, 11, 13),
        DateTime.utc(2026, 11, 16),
        DateTime.utc(2026, 11, 17),
      ]);
      // Acuan hari Minggu = Jumat terakhir.
      expect(hariBursaTerakhir(DateTime.utc(2026, 11, 15), 1),
          [DateTime.utc(2026, 11, 13)]);
      expect(hariBursaTerakhir(DateTime.utc(2026, 11, 17), 0), isEmpty);
    });

    test('selisihHariBursa: akhir pekan saja bukan ketertinggalan', () {
      expect(
          selisihHariBursa(DateTime.utc(2026, 11, 13), DateTime.utc(2026, 11, 15)),
          0);
      expect(
          selisihHariBursa(DateTime.utc(2026, 11, 13), DateTime.utc(2026, 11, 16)),
          1);
      expect(
          selisihHariBursa(DateTime.utc(2026, 11, 12), DateTime.utc(2026, 11, 17)),
          3);
      expect(
          selisihHariBursa(DateTime.utc(2026, 11, 17), DateTime.utc(2026, 11, 12)),
          0);
    });
  });
}

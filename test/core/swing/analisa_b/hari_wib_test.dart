import 'package:flutter_test/flutter_test.dart';
import 'package:zystock/core/swing/analisa_b/hari_wib.dart';

void main() {
  group('awalHariWib (G5)', () {
    test('siang WIB: awal hari = 00.00 WIB = 17.00 UTC hari sebelumnya', () {
      final awal = awalHariWib(DateTime.utc(2026, 12, 15, 5));
      expect(awal, DateTime.utc(2026, 12, 14, 17));
      expect(awal.isUtc, isTrue);
    });

    test('23.59.59 WIB masih hari yang sama', () {
      // 23.59.59 WIB 15 Des = 16.59.59 UTC 15 Des.
      expect(
        awalHariWib(DateTime.utc(2026, 12, 15, 16, 59, 59)),
        DateTime.utc(2026, 12, 14, 17),
      );
    });

    test('tepat 00.00 WIB sudah hari berikutnya', () {
      // 00.00 WIB 16 Des = 17.00 UTC 15 Des.
      expect(
        awalHariWib(DateTime.utc(2026, 12, 15, 17)),
        DateTime.utc(2026, 12, 15, 17),
      );
    });

    test('00.00 sampai 07.00 WIB (masih tanggal lama di UTC)', () {
      // 03.00 WIB 16 Des = 20.00 UTC 15 Des.
      expect(
        awalHariWib(DateTime.utc(2026, 12, 15, 20)),
        DateTime.utc(2026, 12, 15, 17),
      );
    });

    test('pergantian tahun dan bulan', () {
      // 31 Des 2026 18.00 UTC = 1 Jan 2027 01.00 WIB.
      expect(
        awalHariWib(DateTime.utc(2026, 12, 31, 18)),
        DateTime.utc(2026, 12, 31, 17),
      );
    });

    test('masukan waktu lokal diperlakukan sebagai instan yang sama', () {
      final lokal = DateTime.utc(2026, 12, 15, 16, 59).toLocal();
      expect(awalHariWib(lokal), DateTime.utc(2026, 12, 14, 17));
    });
  });

  group('awalHariWibBerikutnya (G5)', () {
    test('tepat 24 jam sesudah awal hari', () {
      final t = DateTime.utc(2026, 12, 15, 5);
      expect(awalHariWibBerikutnya(t), DateTime.utc(2026, 12, 15, 17));
      expect(
        awalHariWibBerikutnya(t).difference(awalHariWib(t)),
        const Duration(hours: 24),
      );
    });

    test('batas atas eksklusif: 17.00 UTC masuk hari berikutnya', () {
      final t = DateTime.utc(2026, 12, 15, 17);
      expect(
        awalHariWib(t),
        awalHariWibBerikutnya(DateTime.utc(2026, 12, 15, 16, 59)),
      );
    });
  });
}

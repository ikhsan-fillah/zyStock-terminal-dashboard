import 'package:flutter_test/flutter_test.dart';
import 'package:zystock/core/seluler/jadwal_ringkasan.dart';

/// Instan UTC dari tanggal dan jam WIB.
DateTime wib(int y, int m, int d, int jam, int menit) =>
    DateTime.utc(y, m, d, jam, menit).subtract(const Duration(hours: 7));

void main() {
  group('periksaJadwal', () {
    // Jumat 4 Des 2026.
    test('21.29 WIB belum waktunya, 21.30 WIB jalan', () {
      final sebelum = periksaJadwal(wib(2026, 12, 4, 21, 29));
      expect(sebelum.lewati, AlasanLewati.belumWaktunya);
      final pas = periksaJadwal(wib(2026, 12, 4, 21, 30));
      expect(pas.jalan, isTrue);
      expect(pas.tanggal, DateTime.utc(2026, 12, 4));
      expect(pas.lewatBatasTunggu, isFalse);
    });

    test('batas tunggu mulai 22.30 WIB', () {
      expect(periksaJadwal(wib(2026, 12, 4, 22, 29)).lewatBatasTunggu, isFalse);
      expect(periksaJadwal(wib(2026, 12, 4, 22, 30)).lewatBatasTunggu, isTrue);
    });

    test('memakai WIB, bukan zona HP: 15.00 UTC adalah 22.00 WIB', () {
      final j = periksaJadwal(DateTime.utc(2026, 12, 4, 15));
      expect(j.jalan, isTrue);
      expect(j.tanggal, DateTime.utc(2026, 12, 4));
    });

    test('Sabtu dan Minggu diam', () {
      for (final hari in [5, 6]) {
        expect(
          periksaJadwal(wib(2026, 12, hari, 22, 0)).lewati,
          AlasanLewati.bukanHariBursa,
        );
      }
    });

    test('libur bursa diam (25 Des 2026, Jumat)', () {
      expect(
        periksaJadwal(wib(2026, 12, 25, 22, 0)).lewati,
        AlasanLewati.bukanHariBursa,
      );
    });

    test('tahun tanpa kalender libur diam', () {
      expect(
        periksaJadwal(wib(2028, 3, 1, 22, 0)).lewati,
        AlasanLewati.kalenderBelumAda,
      );
    });

    test('satu ringkasan per tanggal bursa', () {
      final j = periksaJadwal(
        wib(2026, 12, 4, 22, 30),
        terakhirDikirim: DateTime.utc(2026, 12, 4),
      );
      expect(j.lewati, AlasanLewati.sudahDikirim);
      expect(
        periksaJadwal(
          wib(2026, 12, 7, 22, 0),
          terakhirDikirim: DateTime.utc(2026, 12, 4),
        ).jalan,
        isTrue,
      );
    });
  });
}

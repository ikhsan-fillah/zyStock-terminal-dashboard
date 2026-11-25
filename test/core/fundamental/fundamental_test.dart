import 'package:flutter_test/flutter_test.dart';
import 'package:zystock/core/fundamental/fundamental_calc.dart';
import 'package:zystock/core/fundamental/fundamental_format.dart';
import 'package:zystock/core/fundamental/fundamental_status.dart';
import 'package:zystock/core/status/freshness_status.dart';

void main() {
  // Panduan Fase 2 bagian 3b: bacaan layar Stockbit 24 Nov 2026, dipakai HANYA
  // sebagai data uji rumus.
  group('data uji rasio (toleransi 0,01)', () {
    for (final (nama, close, eps, buku, dividen, saham, per, pbv, y, mcap) in [
      (
        'BBCA',
        5800.0,
        481.49,
        2299.08,
        361.00,
        123.28e9,
        12.05,
        2.52,
        '6,22%',
        'Rp 715,0 T',
      ),
      (
        'TLKM',
        2080.0,
        173.92,
        1234.54,
        223.17,
        99.06e9,
        11.96,
        1.68,
        '10,73%',
        'Rp 206,0 T',
      ),
      (
        'CUAN',
        372.0,
        14.73,
        49.95,
        0.29,
        112.42e9,
        25.25,
        7.45,
        '0,08%',
        'Rp 41,8 T',
      ),
    ]) {
      test(nama, () {
        expect(hitungPer(close, eps), closeTo(per, 0.01));
        expect(hitungPbv(close, buku), closeTo(pbv, 0.01));
        expect(teksPersenPecahan(hitungYield(close, dividen)), y);
        expect(teksKapitalisasi(hitungKapitalisasi(close, saham)), mcap);
      });
    }
  });

  group('kasus tepi', () {
    test('EPS negatif atau nol: PER "-"', () {
      expect(teksRasio(hitungPer(5800, -4.63)), '-');
      expect(teksRasio(hitungPer(5800, 0)), '-');
      expect(teksRasio(hitungPer(5800, null)), '-');
    });

    test('nilai buku tidak positif: PBV "-"', () {
      expect(hitungPbv(100, 0), isNull);
      expect(hitungPbv(100, -5), isNull);
    });

    test('dividen null "-", dividen nol "0,00%"', () {
      expect(teksPersenPecahan(hitungYield(100, null)), '-');
      expect(teksPersenPecahan(hitungYield(100, 0)), '0,00%');
    });

    test('margin: pendapatan nol atau null "-", laba negatif bertanda −', () {
      expect(hitungMargin(10, 0), isNull);
      expect(hitungMargin(10, null), isNull);
      expect(hitungMargin(null, 100), isNull);
      expect(teksPersenPecahan(hitungMargin(-25, 100)), '−25,00%');
    });

    test('tanpa harga tidak ada rasio, tidak pernah 0', () {
      for (final close in [null, 0.0, double.nan]) {
        expect(hitungPer(close, 10), isNull);
        expect(hitungPbv(close, 10), isNull);
        expect(hitungYield(close, 10), isNull);
        expect(hitungKapitalisasi(close, 10), isNull);
      }
      expect(teksKapitalisasi(null), '-');
      expect(teksRasio(null), '-');
    });

    test('kapitalisasi di bawah satu triliun memakai miliar', () {
      expect(teksKapitalisasi(850e9), 'Rp 850,0 B');
      expect(teksKapitalisasi(999.96e9), 'Rp 1,0 T');
      expect(teksKapitalisasi(5000), 'Rp 5.000');
    });
  });

  group('status', () {
    final sekarang = DateTime.utc(2026, 11, 17, 12);
    DateTime umur(Duration d) => sekarang.subtract(d);

    FreshnessStatus keystats({
      bool ada = true,
      bool aktif = true,
      String? kualitas = 'lengkap',
      List<Object?> inti = const [1, 2],
      DateTime? diambil,
    }) => statusKeystats(
      adaBaris: ada,
      aktif: aktif,
      kualitas: kualitas,
      kolomInti: inti,
      diambil: diambil,
      sekarang: sekarang,
    );

    final baru = umur(const Duration(days: 1));

    test('lima nilai', () {
      expect(keystats(diambil: baru), FreshnessStatus.segar);
      expect(
        keystats(diambil: baru, kualitas: 'sebagian'),
        FreshnessStatus.sebagian,
      );
      expect(
        keystats(diambil: baru, inti: [1, null]),
        FreshnessStatus.sebagian,
      );
      expect(
        keystats(diambil: umur(const Duration(days: 20))),
        FreshnessStatus.basi,
      );
      expect(keystats(ada: false), FreshnessStatus.kosong);
      expect(
        keystats(diambil: baru, aktif: false),
        FreshnessStatus.dimatikan,
      );
    });

    test('batas Keystats tepat 14 hari masih segar', () {
      expect(
        keystats(diambil: umur(const Duration(days: 14))),
        FreshnessStatus.segar,
      );
      expect(
        keystats(diambil: umur(const Duration(days: 14, seconds: 1))),
        FreshnessStatus.basi,
      );
    });

    test('batas Profile tepat 40 hari masih segar', () {
      FreshnessStatus profile(Duration d) => statusProfile(
        adaBaris: true,
        kualitas: 'lengkap',
        diambil: umur(d),
        sekarang: sekarang,
      );
      expect(profile(const Duration(days: 40)), FreshnessStatus.segar);
      expect(
        profile(const Duration(days: 40, seconds: 1)),
        FreshnessStatus.basi,
      );
    });

    test('basi menang atas sebagian; tanpa waktu ambil tidak segar', () {
      expect(
        keystats(diambil: umur(const Duration(days: 30)), kualitas: 'sebagian'),
        FreshnessStatus.basi,
      );
      expect(keystats(), FreshnessStatus.sebagian);
    });
  });
}

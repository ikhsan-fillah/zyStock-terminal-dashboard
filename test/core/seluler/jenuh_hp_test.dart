// Hitungan gambar bagian Jenuh bawah di HP (HJ4 sampai HJ6).
import 'package:flutter_test/flutter_test.dart';
import 'package:zystock/core/pemindai/jenuh_bawah.dart';
import 'package:zystock/core/seluler/jenuh_hp.dart';

void main() {
  group('alat ukur batas (HJ5)', () {
    test('StochRSI: skala 0..100, batas di bawah 20', () {
      final u = ukurStoch(4.9);
      expect(u.dari, 0);
      expect(u.sampai, closeTo(0.2, 1e-9));
      expect(u.posisi, closeTo(0.049, 1e-9));
      expect(ukurStoch(null).posisi, isNull);
    });

    test('histogram: nol di tengah, batas p10 ke kiri', () {
      final u = ukurHistogram(-0.95, -0.89);
      expect(u.dari, 0);
      expect(u.sampai, closeTo(0.25, 1e-9));
      expect(u.posisi, closeTo((1.78 - 0.95) / 3.56, 1e-9));
      // p10 tidak negatif: batasnya "di bawah nol".
      expect(ukurHistogram(-1, 0.5).sampai, closeTo(0.5, 1e-9));
      expect(ukurHistogram(null, -1).posisi, isNull);
      expect(ukurHistogram(0, null).posisi, closeTo(0.5, 1e-9));
    });

    test('dekat support: -3% sampai 8%, batas 0 sampai 3%', () {
      final u = ukurSupport(2.6);
      expect(u.dari, closeTo(3 / 11, 1e-9));
      expect(u.sampai, closeTo(6 / 11, 1e-9));
      expect(u.posisi, closeTo(5.6 / 11, 1e-9));
      expect(ukurSupport(40).posisi, 1);
      expect(ukurSupport(-40).posisi, 0);
      expect(ukurSupport(null).posisi, isNull);
    });

    test('high kemarin dan volume', () {
      final h = ukurHigh(2360, 2340);
      expect(h.dari, 0.5);
      expect(h.sampai, 1);
      expect(h.posisi, greaterThan(0.5));
      expect(ukurHigh(2300, 2340).posisi, lessThan(0.5));
      expect(ukurHigh(2300, null).posisi, isNull);
      final v = ukurVolume(1.53);
      expect(v.dari, 0.5);
      expect(v.posisi, closeTo(1.53 / 2.4, 1e-9));
      expect(ukurVolume(null).posisi, isNull);
    });
  });

  test('pil umur: Pantau 5, Berbalik 4, Batal tanpa pil', () {
    expect(pilUmur(KondisiJenuh.pantau, 4), (isi: 4, total: 5));
    expect(pilUmur(KondisiJenuh.berbalik, 3), (isi: 3, total: 4));
    expect(pilUmur(KondisiJenuh.berbalik, 0), (isi: 0, total: 4));
    expect(pilUmur(KondisiJenuh.batal, 0), isNull);
    expect(pilUmur(null, null), isNull);
  });

  group('garis lantai support (HJ4)', () {
    test('support jadi garis nol, di bawahnya negatif', () {
      expect(skalaGarisJenuh([120, 90, 110], 100), [1, -0.5, 0.5]);
    });

    test('tanpa support: terendah jadi dasar', () {
      expect(skalaGarisJenuh([100, 200, 150], null), [0, 1, 0.5]);
    });

    test('harga datar tidak membagi nol', () {
      expect(skalaGarisJenuh([100, 100], 100), [0, 0]);
      expect(skalaGarisJenuh(const [], 100), isEmpty);
    });
  });
}

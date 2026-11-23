import 'package:flutter_test/flutter_test.dart';
import 'package:zystock/core/indikator/sr_fibo.dart';

/// Vektor emas (dihitung tangan). 24 bar; high h, low = h - 2.
/// Pivot tinggi: bar 5 (15) dan bar 15 (15,1). Pivot rendah: bar 10 (8) dan
/// bar 20 (8). Bar 21 sampai 23 hanya penutup jendela.
const List<double> _h = [
  10, 11, 12, 13, 14, 15, 14, 13, 12, 11, //
  10, 11, 12, 13, 14, 15.1, 14, 13, 12, 11, //
  10, 11, 12, 13,
];
final List<double> _l = [for (final x in _h) x - 2];

void main() {
  group('cariPivot', () {
    test('menemukan empat pivot pada vektor emas', () {
      final p = cariPivot(_h, _l);
      expect(p.map((e) => (e.indeks, e.harga, e.tinggi)).toList(), [
        (5, 15.0, true),
        (10, 8.0, false),
        (15, 15.1, true),
        (20, 8.0, false),
      ]);
    });
    test('bar terakhir tidak jadi pivot (tanpa masa depan)', () {
      final h = <double>[1, 2, 3, 4, 5, 6, 7, 8, 9, 10];
      expect(cariPivot(h, h).where((p) => p.indeks >= h.length - 3), isEmpty);
    });
    test('dataran tinggi dihitung sekali', () {
      final h = <double>[1, 2, 3, 9, 9, 3, 2, 1];
      final p = cariPivot(h, [for (final x in h) x - 0.5], jendela: 2);
      expect(p.where((e) => e.tinggi).map((e) => e.indeks), [3]);
    });
  });

  group('hitungSupportResist', () {
    test('menggabung pivot dalam 1% dan menghitung sentuhan', () {
      final sr = hitungSupportResist(_h, _l, 12);
      expect(sr.resist, hasLength(1));
      expect(sr.resist.single.harga, closeTo(15.05, 1e-9));
      expect(sr.resist.single.sentuhan, 2);
      expect(sr.support, hasLength(1));
      expect(sr.support.single.harga, closeTo(8, 1e-9));
      expect(sr.support.single.sentuhan, 2);
    });
    test('level terdekat dulu, paling banyak 3 per sisi', () {
      // Tiga puncak berjauhan 20, 30, 40, 50 di atas harga 5.
      final h = <double>[];
      for (final puncak in [20.0, 30.0, 40.0, 50.0]) {
        h.addAll([
          puncak - 3,
          puncak - 2,
          puncak - 1,
          puncak,
          puncak - 1,
          puncak - 2,
          puncak - 3,
        ]);
      }
      h.addAll([1, 1, 1]);
      final sr = hitungSupportResist(h, [for (final x in h) x - 100], 5);
      expect(sr.resist.map((e) => e.harga), [20.0, 30.0, 40.0]);
    });
    test('hanya pivot dalam riwayat terakhir yang dihitung', () {
      final sr = hitungSupportResist(_h, _l, 12, riwayat: 15);
      // Bar 5 dan 10 di luar 15 bar terakhir (indeks >= 9 hanya 10, 15, 20).
      expect(sr.resist.single.harga, closeTo(15.1, 1e-9));
      expect(sr.resist.single.sentuhan, 1);
    });
    test('harga acuan kosong: tidak ada level (bukan 0)', () {
      final sr = hitungSupportResist(_h, _l, null);
      expect(sr.support, isEmpty);
      expect(sr.resist, isEmpty);
    });
    test('level tidak berubah saat jendela tampilan dipotong', () {
      // Fungsi menerima riwayat penuh; tampilan 10 bar terakhir tidak
      // mengubah masukan, jadi hasilnya sama persis.
      final penuh = hitungSupportResist(_h, _l, 12);
      final ulang = hitungSupportResist(List.of(_h), List.of(_l), 12);
      expect(ulang.resist.single.harga, penuh.resist.single.harga);
      expect(ulang.support.single.harga, penuh.support.single.harga);
    });
  });

  group('hitungSupportResist sertakanRentang (USULAN, S/R ikut zoom)', () {
    // Bar 3 sampai 5 hanya pengisi: tidak ada pivot. High tertinggi 20 ada
    // di tepi kanan (bukan pivot); low terendah 8 di tepi kiri (bukan pivot).
    final h = <double>[13, 11, 12, 13, 14, 20];
    final l = <double>[8, 9, 10, 11, 12, 18];
    test('bawaan (false): tanpa pivot tidak ada level', () {
      final sr = hitungSupportResist(h, l, 12);
      expect(sr.support, isEmpty);
      expect(sr.resist, isEmpty);
    });
    test('true: high dan low rentang ikut sebagai level', () {
      final sr = hitungSupportResist(h, l, 12, sertakanRentang: true);
      expect(sr.resist.single.harga, 20);
      expect(sr.resist.single.sentuhan, 1);
      expect(sr.support.single.harga, 8);
      expect(sr.support.single.sentuhan, 1);
    });
    test('true: pivot yang sama tidak dihitung dua kali', () {
      // Vektor emas: pivot tinggi 15.1 (bar 15) dan rendah 8 (bar 10, 20).
      final sr = hitungSupportResist(_h, _l, 12, sertakanRentang: true);
      expect(sr.resist.single.harga, closeTo(15.05, 1e-9));
      expect(sr.resist.single.sentuhan, 2);
      expect(sr.support.single.harga, closeTo(8, 1e-9));
      expect(sr.support.single.sentuhan, 2);
    });
  });

  group('hitungFibo', () {
    test('gerakan terbesar dari pivot: 8 naik ke 15,1; 0% di ujung', () {
      final f = hitungFibo(_h, _l)!;
      expect(f.dariPivot, isTrue);
      expect(f.naik, isTrue);
      expect((f.indeksAwal, f.indeksAkhir), (10, 15));
      expect(f.level.map((e) => e.persen), levelFibo);
      final harga = f.level.map((e) => e.harga).toList();
      expect(harga[0], closeTo(15.1, 1e-9)); // 0%
      expect(harga[1], closeTo(13.4244, 1e-9)); // 23,6%
      expect(harga[2], closeTo(12.3878, 1e-9)); // 38,2%
      expect(harga[3], closeTo(11.55, 1e-9)); // 50%
      expect(harga[4], closeTo(10.7122, 1e-9)); // 61,8%
      expect(harga[5], closeTo(9.5194, 1e-9)); // 78,6%
      expect(harga[6], closeTo(8, 1e-9)); // 100%
    });
    test('tanpa gerakan 4%: jatuh ke high dan low rentang', () {
      final h = <double>[
        100,
        100.2,
        100.4,
        100.6,
        100.8,
        101,
        101.2,
        101.4,
        101.6,
        101.8,
      ];
      final l = [for (final x in h) x - 0.1];
      final f = hitungFibo(h, l)!;
      expect(f.dariPivot, isFalse);
      expect(f.hargaAwal, closeTo(99.9, 1e-9));
      expect(f.hargaAkhir, closeTo(101.8, 1e-9));
      expect(f.level.first.harga, closeTo(101.8, 1e-9));
      expect(f.level.last.harga, closeTo(99.9, 1e-9));
    });
    test('gerakan turun: 0% di dasar', () {
      final h = [for (var i = 0; i < 10; i++) 100.0 - i * 3];
      final f = hitungFibo(h, [for (final x in h) x - 1])!;
      expect(f.naik, isFalse);
      expect(f.level.first.harga, closeTo(h.last - 1, 1e-9));
      expect(f.level.last.harga, closeTo(h.first, 1e-9));
    });
    test('data kurang atau rata: null', () {
      expect(hitungFibo([1.0], [1.0]), isNull);
      expect(hitungFibo([5.0, 5.0, 5.0], [5.0, 5.0, 5.0]), isNull);
    });
  });
}

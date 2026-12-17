import 'package:flutter_test/flutter_test.dart';
import 'package:zystock/core/indikator/gap_harga.dart';

/// Bar: (buka, tinggi, rendah, tutup).
typedef _Bar = (double, double, double, double);

List<GapHarga> _cari(
  List<_Bar> bar, {
  List<DateTime>? tanggal,
  double minimal = gapMinimalBawaan,
  int riwayat = riwayatGapBawaan,
}) {
  // Hari berurutan tanpa selisih besar (Senin sampai Jumat bergantian tidak
  // penting; selisih 1 hari kalender cukup).
  final t =
      tanggal ??
      [for (var i = 0; i < bar.length; i++) DateTime(2026, 1, 1 + i)];
  return cariGapHarga(
    tanggal: t,
    buka: [for (final b in bar) b.$1],
    tinggi: [for (final b in bar) b.$2],
    rendah: [for (final b in bar) b.$3],
    tutup: [for (final b in bar) b.$4],
    minimal: minimal,
    riwayat: riwayat,
  );
}

const _Bar _datar = (100, 101, 99, 100);

void main() {
  group('cariGapHarga', () {
    test('gap naik 5% yang belum tersentuh: zona = high kemarin sampai low '
        'hari ini', () {
      final g = _cari([
        _datar,
        (106, 110, 105, 109), // low 105 > high 101: ukuran 4/101
        (110, 112, 108, 111),
      ]);
      expect(g, hasLength(1));
      expect(g.single.naik, isTrue);
      expect(g.single.bawah, 101);
      expect(g.single.atas, 105);
      expect(g.single.sebagian, isFalse);
      expect(g.single.indeks, 1);
      expect(g.single.ukuran, closeTo(4 / 101, 1e-9));
      // 3,96%: kelas kecil.
      expect(g.single.kelas, KelasGap.kecil);
    });

    test('gap di bawah ukuran minimal tidak dikembalikan', () {
      final g = _cari([
        _datar,
        (103, 105, 102, 104), // 1/101 = 0,99%
      ]);
      expect(g, isEmpty);
    });

    test('gap yang baru tersentuh sebagian tampil dengan sisa zonanya', () {
      final g = _cari([
        _datar,
        (106, 110, 105, 109),
        (108, 109, 103, 104), // low 103: masuk zona (101..105), belum tembus
      ]);
      expect(g, hasLength(1));
      expect(g.single.bawahAsli, 101);
      expect(g.single.atasAsli, 105);
      expect(g.single.bawah, 101);
      expect(g.single.atas, 103);
      expect(g.single.sebagian, isTrue);
    });

    test('gap yang sudah tertutup penuh tidak dikembalikan', () {
      final g = _cari([
        _datar,
        (106, 110, 105, 109),
        (108, 109, 100, 101), // low 100 <= 101: melewati sisi jauh zona
      ]);
      expect(g, isEmpty);
    });

    test('low tepat di sisi jauh zona menutup gap', () {
      final g = _cari([_datar, (106, 110, 105, 109), (108, 109, 101, 102)]);
      expect(g, isEmpty);
    });

    test('gap turun: zona = high hari ini sampai low kemarin, mengecil dari '
        'bawah', () {
      final g = _cari([
        _datar,
        (95, 96, 93, 94), // high 96 < low 99: zona 96..99
        (94, 97, 93, 95), // high 97: masuk zona dari bawah
      ]);
      expect(g, hasLength(1));
      expect(g.single.naik, isFalse);
      expect(g.single.bawahAsli, 96);
      expect(g.single.atasAsli, 99);
      expect(g.single.bawah, 97);
      expect(g.single.atas, 99);
      expect(g.single.ukuran, closeTo(3 / 99, 1e-9));
    });

    test('gap turun yang ditembus penuh hilang', () {
      final g = _cari([
        _datar,
        (95, 96, 93, 94),
        (94, 100, 93, 99), // high 100 >= 99
      ]);
      expect(g, isEmpty);
    });

    test(
      'pergerakan lebih dari 35% dalam sehari dilewati (bukan gap pasar)',
      () {
        final g = _cari([
          _datar,
          (150, 160, 140, 155), // buka +50% dari tutup kemarin
        ]);
        expect(g, isEmpty);
      },
    );

    test('jeda lebih dari 6 hari kalender dilewati', () {
      final g = _cari(
        [_datar, (106, 110, 105, 109)],
        tanggal: [DateTime(2026, 1, 1), DateTime(2026, 1, 20)],
      );
      expect(g, isEmpty);
    });

    test('hanya bar dalam riwayat yang boleh membuka gap', () {
      final bar = <_Bar>[
        _datar,
        (106, 110, 105, 109), // gap di indeks 1
        (110, 112, 108, 111),
        (111, 113, 109, 112),
      ];
      expect(_cari(bar, riwayat: 4), hasLength(1));
      // Riwayat 2: hanya indeks 2 dan 3 yang boleh membuka gap.
      expect(_cari(bar, riwayat: 2), isEmpty);
    });

    test('bar sebelum riwayat tetap dipakai menutup/menyempit gap', () {
      // Gap dibuka di indeks 3 (dalam riwayat 3); tidak ada bar sebelum itu
      // yang bisa menutupnya, tetapi bar sesudahnya bisa.
      final bar = <_Bar>[
        _datar,
        _datar,
        _datar,
        (106, 110, 105, 109),
        (108, 109, 100, 101),
      ];
      expect(_cari(bar, riwayat: 3), isEmpty);
    });

    test('data lebih pendek dari dua bar: kosong tanpa galat', () {
      expect(_cari([_datar]), isEmpty);
      expect(_cari([]), isEmpty);
    });
  });

  group('kelas ukuran', () {
    GapHarga g(double ukuran) => GapHarga(
      indeks: 1,
      tanggal: DateTime(2026),
      naik: true,
      bawahAsli: 100,
      atasAsli: 100 * (1 + ukuran),
      bawah: 100,
      atas: 100 * (1 + ukuran),
    );

    test('3 sampai 5% kecil, 5 sampai 10% sedang, 10% ke atas besar', () {
      expect(g(0.03).kelas, KelasGap.kecil);
      expect(g(0.0499).kelas, KelasGap.kecil);
      expect(g(0.05).kelas, KelasGap.sedang);
      expect(g(0.0999).kelas, KelasGap.sedang);
      expect(g(0.10).kelas, KelasGap.besar);
      expect(g(0.30).kelas, KelasGap.besar);
    });
  });

  group('jarakDari', () {
    final gap = GapHarga(
      indeks: 1,
      tanggal: DateTime(2026),
      naik: true,
      bawahAsli: 80,
      atasAsli: 90,
      bawah: 80,
      atas: 90,
    );

    test('zona di bawah harga: negatif, dihitung dari sisi atas zona', () {
      expect(gap.jarakDari(100), closeTo(-0.10, 1e-9));
    });

    test('zona di atas harga: positif, dihitung dari sisi bawah zona', () {
      expect(gap.jarakDari(70), closeTo(10 / 70, 1e-9));
    });

    test('harga di dalam zona: 0', () {
      expect(gap.jarakDari(85), 0);
    });
  });

  group('pilihGapTerdekat', () {
    GapHarga g(double bawah, double atas, {bool naik = true}) => GapHarga(
      indeks: 1,
      tanggal: DateTime(2026),
      naik: naik,
      bawahAsli: bawah,
      atasAsli: atas,
      bawah: bawah,
      atas: atas,
    );

    test('memisahkan di bawah dan di atas, terdekat dulu, dengan batas', () {
      final semua = [
        g(50, 55), // jauh di bawah
        g(90, 95), // dekat di bawah
        g(70, 75),
        g(60, 62),
        g(110, 115), // dekat di atas
        g(140, 150),
        g(120, 125),
      ];
      final p = pilihGapTerdekat(semua, 100);
      expect(p.dibawah.map((e) => e.atas), [95, 75, 62]);
      expect(p.diatas.map((e) => e.bawah), [110, 120]);
    });

    test('tanpa gap: dua daftar kosong', () {
      final p = pilihGapTerdekat(const [], 100);
      expect(p.dibawah, isEmpty);
      expect(p.diatas, isEmpty);
    });
  });
}

import 'package:flutter_test/flutter_test.dart';
import 'package:zystock/core/seluler/detail_navigasi.dart';

void main() {
  group('bagianTersedia', () {
    test('saham: enam bagian berurutan', () {
      expect(
        bagianTersedia(indeks: false, adaAnalisa: true),
        BagianLompat.values,
      );
    });

    test('saham tanpa analisa: chip Analisa tidak ada', () {
      expect(
        bagianTersedia(indeks: false, adaAnalisa: false),
        isNot(contains(BagianLompat.analisa)),
      );
    });

    test('IHSG: hanya Chart dan Analisa', () {
      expect(bagianTersedia(indeks: true, adaAnalisa: true), [
        BagianLompat.chart,
        BagianLompat.analisa,
      ]);
    });

    test('hanya satu bagian: tidak ada chip', () {
      expect(bagianTersedia(indeks: true, adaAnalisa: false), isEmpty);
    });
  });

  group('bagianAktif', () {
    const urut = BagianLompat.values;

    test('yang atasnya terdekat di bawah batas', () {
      final a = bagianAktif(
        {
          BagianLompat.chart: -400,
          BagianLompat.analisa: -20,
          BagianLompat.teknikal: 300,
        },
        100,
        urut,
      );
      expect(a, BagianLompat.analisa);
    });

    test('bagian yang belum terbangun diabaikan', () {
      expect(
        bagianAktif({BagianLompat.berita: 50}, 100, urut),
        BagianLompat.berita,
      );
    });

    test('belum ada yang melewati batas: bagian pertama', () {
      expect(
        bagianAktif(
          {BagianLompat.chart: 400, BagianLompat.analisa: 900},
          100,
          urut,
        ),
        BagianLompat.chart,
      );
      expect(bagianAktif({}, 100, urut), BagianLompat.chart);
    });

    test('tepat di batas ikut dihitung', () {
      expect(
        bagianAktif(
          {BagianLompat.chart: -10, BagianLompat.analisa: 100},
          100,
          urut,
        ),
        BagianLompat.analisa,
      );
    });

    test('di dasar halaman: bagian terakhir', () {
      expect(
        bagianAktif(
          {BagianLompat.berita: -300, BagianLompat.ml: 500},
          100,
          urut,
          diDasar: true,
        ),
        BagianLompat.ml,
      );
    });

    test('daftar urut kosong tidak melempar', () {
      expect(bagianAktif({}, 100, const []), BagianLompat.chart);
    });
  });

  group('Watchlist saya', () {
    const daftar = ['BBCA', 'CUAN', 'DOOH', 'MMIX'];

    test('posisi i/N', () {
      expect(posisiWatchlist(daftar, 'CUAN'), (urutan: 2, total: 4));
      expect(posisiWatchlist(daftar, 'BBCA'), (urutan: 1, total: 4));
    });

    test('bukan watchlist: tanpa posisi dan tanpa tetangga', () {
      expect(posisiWatchlist(daftar, 'TLKM'), isNull);
      expect(tetanggaWatchlist(daftar, 'TLKM', berikut: true), isNull);
      expect(posisiWatchlist(const [], 'BBCA'), isNull);
    });

    test('tetangga berikut dan sebelumnya, tanpa putaran balik', () {
      expect(tetanggaWatchlist(daftar, 'CUAN', berikut: true), 'DOOH');
      expect(tetanggaWatchlist(daftar, 'CUAN', berikut: false), 'BBCA');
      expect(tetanggaWatchlist(daftar, 'BBCA', berikut: false), isNull);
      expect(tetanggaWatchlist(daftar, 'MMIX', berikut: true), isNull);
    });
  });

  test('arahGeser (KM8): lebih dari 110 px atau 700 px per detik', () {
    // Jarak saja.
    expect(arahGeser(-111, 0), isTrue);
    expect(arahGeser(111, null), isFalse);
    expect(arahGeser(-110, 0), isNull);
    // Kecepatan saja.
    expect(arahGeser(-20, -701), isTrue);
    expect(arahGeser(20, 701), isFalse);
    expect(arahGeser(-20, -700), isNull);
    // Disentak balik ke arah semula: batal.
    expect(arahGeser(-150, 900), isNull);
  });
}

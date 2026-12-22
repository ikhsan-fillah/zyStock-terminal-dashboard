import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:zystock/data/models/price_bar.dart';
import 'package:zystock/features/teknikal/model_contoh_v2.dart';
import 'package:zystock/features/teknikal_saham/domain/kategori_candlestick.dart';
import 'package:zystock/features/teknikal_saham/domain/model_hasil.dart';

import 'bantu_bar.dart';

/// Candle (open, high, low, close).
typedef C = (double, double, double, double);

PriceBar _b(int i, C c) =>
    bar(i, c.$4, open: c.$1, high: c.$2, low: c.$3);

/// Enam bar pembuka: tutup turun (-1), naik (1), atau datar (0), diikuti pola.
List<PriceBar> deret(int tren, List<C> pola) {
  final awal = [
    for (var i = 0; i < 6; i++) 100.0 - tren * (5 - i) * 4,
  ];
  return [
    for (final (i, c) in awal.indexed) bar(i, c),
    for (final (i, c) in pola.indexed) _b(awal.length + i, c),
  ];
}

Set<JenisKondisi> terdeteksi(List<PriceBar> b) =>
    {for (final k in polaDiBar(b, b.length - 1)) k.jenis};

KeyakinanPola? keyakinan(List<PriceBar> b, JenisKondisi j) =>
    polaDiBar(b, b.length - 1).where((k) => k.jenis == j).firstOrNull?.keyakinan;

typedef Kasus = ({
  JenisKondisi jenis,
  int tren,
  List<C> cocok,
  List<C> tidak,
});

const List<Kasus> kasus = [
  // Tepat di ambang b = 0,05 r.
  (
    jenis: JenisKondisi.doji,
    tren: 0,
    cocok: [(100, 105, 95, 100.5)],
    tidak: [(100, 105, 95, 100.6)],
  ),
  // b = 0,3 r tepat.
  (
    jenis: JenisKondisi.spinningTop,
    tren: 0,
    cocok: [(100, 106.5, 96.5, 103)],
    tidak: [(100, 106.5, 96.5, 103.1)],
  ),
  // b = 0,9 r tepat.
  (
    jenis: JenisKondisi.marubozu,
    tren: 0,
    cocok: [(100, 109.5, 99.5, 109)],
    tidak: [(100, 109.5, 99.5, 108.8)],
  ),
  // w = 2 b tepat.
  (
    jenis: JenisKondisi.hammer,
    tren: -1,
    cocok: [(100, 103, 94, 103)],
    tidak: [(100, 103, 94.1, 103)],
  ),
  (
    jenis: JenisKondisi.hangingMan,
    tren: 1,
    cocok: [(100, 103, 94, 103)],
    tidak: [(100, 105, 94, 103)],
  ),
  (
    jenis: JenisKondisi.invertedHammer,
    tren: -1,
    cocok: [(100, 109, 100, 103)],
    tidak: [(100, 108.9, 100, 103)],
  ),
  (
    jenis: JenisKondisi.shootingStar,
    tren: 1,
    cocok: [(103, 109, 100, 100)],
    tidak: [(103, 109, 97, 100)],
  ),
  // open_t = close_{t-1} dan close_t = open_{t-1}: tepat menelan, body sama
  // besar (satu syarat gagal, tetap tampil sebagai sedang).
  (
    jenis: JenisKondisi.bullishEngulfing,
    tren: -1,
    cocok: [(105, 106, 99, 100), (99, 108, 98, 107)],
    tidak: [(105, 106, 99, 100), (101, 108, 98, 107)],
  ),
  (
    jenis: JenisKondisi.bearishEngulfing,
    tren: 1,
    cocok: [(100, 106, 99, 105), (106, 107, 97, 98)],
    tidak: [(100, 106, 99, 105), (104, 107, 97, 98)],
  ),
  (
    jenis: JenisKondisi.harami,
    tren: 0,
    cocok: [(110, 111, 99, 100), (103, 108, 102, 107)],
    tidak: [(110, 111, 99, 100), (103, 113, 102, 112)],
  ),
  (
    jenis: JenisKondisi.morningStar,
    tren: 0,
    cocok: [(110, 111, 99, 100), (98, 100, 96, 98.5), (99, 109, 98, 108)],
    // Tutup tepat di tengah body bar pertama.
    tidak: [(110, 111, 99, 100), (98, 100, 96, 98.5), (99, 109, 98, 105)],
  ),
  (
    jenis: JenisKondisi.eveningStar,
    tren: 0,
    cocok: [(100, 111, 99, 110), (112, 114, 110, 111.5), (111, 112, 101, 102)],
    tidak: [(100, 111, 99, 110), (112, 114, 110, 111.5), (111, 112, 101, 105)],
  ),
  (
    jenis: JenisKondisi.threeWhiteSoldiers,
    tren: 0,
    cocok: [(100, 106, 99, 105), (103, 111, 102, 110), (108, 116, 107, 115)],
    tidak: [(100, 106, 99, 105), (103, 111, 102, 110), (108, 116, 107, 109)],
  ),
  (
    jenis: JenisKondisi.threeBlackCrows,
    tren: 0,
    cocok: [(115, 116, 109, 110), (112, 113, 104, 105), (107, 108, 99, 100)],
    tidak: [(115, 116, 109, 110), (112, 113, 104, 105), (107, 108, 99, 106)],
  ),
];

/// Jenis pola menurut id kartu edukasi.
const Map<String, JenisKondisi> jenisKartu = {
  'doji': JenisKondisi.doji,
  'spinning-top': JenisKondisi.spinningTop,
  'marubozu': JenisKondisi.marubozu,
  'hammer': JenisKondisi.hammer,
  'hanging-man': JenisKondisi.hangingMan,
  'inverted-hammer': JenisKondisi.invertedHammer,
  'shooting-star': JenisKondisi.shootingStar,
  'bullish-engulfing': JenisKondisi.bullishEngulfing,
  'bearish-engulfing': JenisKondisi.bearishEngulfing,
  'harami': JenisKondisi.harami,
  'morning-star': JenisKondisi.morningStar,
  'evening-star': JenisKondisi.eveningStar,
  'three-white-soldiers': JenisKondisi.threeWhiteSoldiers,
  'three-black-crows': JenisKondisi.threeBlackCrows,
};

void main() {
  test('kasus buatan tangan mencakup 14 pola', () {
    expect(kasus.map((k) => k.jenis).toSet(), jenisKartu.values.toSet());
  });

  for (final k in kasus) {
    group(k.jenis.name, () {
      test('cocok', () {
        expect(terdeteksi(deret(k.tren, k.cocok)), contains(k.jenis));
      });
      test('tidak cocok', () {
        expect(
          terdeteksi(deret(k.tren, k.tidak)),
          isNot(contains(k.jenis)),
        );
      });
    });
  }

  group('syarat dan keyakinan', () {
    const hammer = [(100.0, 103.0, 94.0, 103.0)];

    test('tren pembanding adalah inti pada bentuk hammer', () {
      expect(terdeteksi(deret(0, hammer)), isNot(contains(JenisKondisi.hammer)));
      expect(
        terdeteksi(deret(1, hammer)),
        isNot(contains(JenisKondisi.hammer)),
      );
    });

    test('engulfing 4/4 tinggi, tanpa tren turun sedang', () {
      const pola = [(105.0, 106.0, 99.0, 100.0), (99.0, 109.0, 98.0, 108.0)];
      expect(
        keyakinan(deret(-1, pola), JenisKondisi.bullishEngulfing),
        KeyakinanPola.tinggi,
      );
      expect(
        keyakinan(deret(0, pola), JenisKondisi.bullishEngulfing),
        KeyakinanPola.sedang,
      );
    });

    test('r = 0 dilewati', () {
      expect(terdeteksi(deret(0, [(100, 100, 100, 100)])), isEmpty);
    });
  });

  group('kategori', () {
    List<PriceBar> panjang(Map<int, C> pola, {int n = 20}) => [
          for (var i = 0; i < n; i++)
            pola[i] == null ? bar(i, 100) : _b(i, pola[i]!),
        ];
    const doji = (100.0, 105.0, 95.0, 100.0);
    const naik = (100.0, 110.0, 100.0, 110.0);

    test('9 bar kurang, 10 bar dinilai', () {
      expect(
        hitungKategoriCandlestick(panjang({}, n: 9)),
        const DataKurang(KategoriTeknikal.candlestick, butuh: 10, punya: 9),
      );
      expect(
        hitungKategoriCandlestick(panjang({}, n: 10)),
        const TidakAda(KategoriTeknikal.candlestick),
      );
    });

    test('hanya pola yang berakhir di 5 bar terakhir', () {
      expect(
        hitungKategoriCandlestick(panjang({14: doji})),
        isA<TidakAda>(),
      );
      final h = hitungKategoriCandlestick(panjang({15: doji})) as Cocok;
      expect(h.kondisi.single.indeksAkhir, 15);
      expect(ukuran(h.kondisi.single, KunciUkuran.akhirPola).barLalu, 4);
    });

    test('maksimal 3, yang paling baru lebih dulu', () {
      final h = hitungKategoriCandlestick(
        panjang({15: doji, 16: doji, 17: doji, 18: doji}),
      ) as Cocok;
      expect([for (final k in h.kondisi) k.indeksAkhir], [18, 17, 16]);
    });

    test('searah: arah itu; campuran: netral', () {
      expect(
        (hitungKategoriCandlestick(panjang({19: naik})) as Cocok).arahKategori,
        ArahKondisi.naik,
      );
      expect(
        (hitungKategoriCandlestick(panjang({16: doji, 19: naik})) as Cocok)
            .arahKategori,
        ArahKondisi.netral,
      );
    });
  });

  group('fixture edukasi (14 kartu, bar sampai akhir pola)', () {
    final halaman = uraiHalamanContohV2(
      File(SubTabV2.candlestick.jalurAset).readAsStringSync(),
      berkas: SubTabV2.candlestick.berkas,
      harapan: SubTabV2.candlestick,
    );

    test('semua pola punya kartu', () {
      expect(halaman.kartu.map((k) => k.id).toSet(), jenisKartu.keys.toSet());
    });

    for (final kartu in halaman.kartu) {
      test(kartu.id, () {
        final grafik = kartu.grafik.single;
        // Batas pola = kotak pertama; bar sesudahnya dibuang.
        final akhir = grafik.kotak.first.i1;
        final b = [
          for (var i = 0; i <= akhir; i++)
            _b(
              i,
              (
                grafik.bar[i].o,
                grafik.bar[i].h,
                grafik.bar[i].l,
                grafik.bar[i].c,
              ),
            ),
        ];
        final jenis = jenisKartu[kartu.id]!;
        final syarat = syaratPola(b, akhir, jenis);
        expect(
          terdeteksi(b),
          contains(jenis),
          reason: 'syarat: $syarat\nbar: ${[
            for (var i = akhir - 2; i <= akhir; i++)
              (grafik.bar[i].o, grafik.bar[i].h, grafik.bar[i].l, grafik.bar[i].c)
          ]}',
        );
        final utama = utamaDiBar(polaDiBar(b, akhir));
        final lain = [
          for (final k in polaDiBar(b, akhir))
            if (k.jenis != jenis) '${k.jenis.name} ${k.keyakinan!.name}',
        ];
        // ignore: avoid_print
        print(
          '${kartu.id}: ${keyakinan(b, jenis)!.name}, '
          'terpilih ${utama.jenis.name}, juga: ${lain.join(', ')}',
        );
      });
    }
  });
}

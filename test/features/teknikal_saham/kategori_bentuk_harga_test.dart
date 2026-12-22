import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:zystock/core/indikator/sr_fibo.dart';
import 'package:zystock/data/models/price_bar.dart';
import 'package:zystock/features/teknikal/model_contoh.dart';
import 'package:zystock/features/teknikal_saham/domain/kategori_bentuk_harga.dart';
import 'package:zystock/features/teknikal_saham/domain/kategori_indikator.dart';
import 'package:zystock/features/teknikal_saham/domain/model_hasil.dart';

import 'bantu_bar.dart';

/// Bar dari titik zigzag (high = low = close), [volume] per indeks.
List<PriceBar> seri(
  List<(int, double)> titik, {
  Map<int, int> volume = const {},
}) => [
  for (final (i, c) in zigzag(titik).indexed)
    bar(i, c, volume: volume[i] ?? 1000),
];

/// Cermin harga terhadap 200 (puncak jadi dasar).
List<(int, double)> cermin(List<(int, double)> t) => [
  for (final (i, h) in t) (i, 200 - h),
];

Set<JenisKondisi> ada(List<PriceBar> b) => {
  for (final k in bentukTerdeteksi(b, srDari(b))) k.jenis,
};

KondisiTerdeteksi? cari(List<PriceBar> b, JenisKondisi j) =>
    bentukTerdeteksi(b, srDari(b)).where((k) => k.jenis == j).firstOrNull;

/// Bar beramplitudo: tiap bar punya rentang 1 di sekitar [tutup].
List<PriceBar> berentang(List<double> tutup) => [
  for (final (i, c) in tutup.indexed)
    bar(i, c, open: c, high: c + 0.5, low: c - 0.5),
];

PriceBar ubah(PriceBar b, {double? high, double? low, double? close}) => bar(
  b.tradeDate.difference(DateTime.utc(2026, 1, 1)).inDays,
  close ?? b.close!,
  open: b.open,
  high: high ?? b.high,
  low: low ?? b.low,
);

// Naik berundak: puncak 110, 125, 140; lembah 100, 112, 128.
const naik = [
  (0, 90.0),
  (12, 110.0),
  (22, 100.0),
  (34, 125.0),
  (44, 112.0),
  (56, 140.0),
  (66, 128.0),
  (69, 132.0),
];

// Puncak ganda 100 dan lembah 90 di antaranya, lalu turun.
List<(int, double)> puncakGanda({
  double puncak2 = 100,
  double lembah = 90,
  int jarak = 20,
}) => [
  (0, 80),
  (12, 100),
  (12 + jarak ~/ 2, lembah),
  (12 + jarak, puncak2),
  (12 + jarak + 14, 80),
  (69, 80),
];

void main() {
  group('uptrend dan downtrend', () {
    test('cocok 4/4 tinggi', () {
      final k = cari(seri(naik), JenisKondisi.uptrend)!;
      expect(k.keyakinan, KeyakinanPola.tinggi);
      expect(k.arah, ArahKondisi.naik);
      expect(k.slug, 'uptrend');
    });
    test('puncak terakhir lebih rendah: tidak tampil', () {
      final t = [...naik]
        ..[5] = (56, 120.0)
        ..[6] = (66, 114.0)
        ..[7] = (69, 118.0);
      expect(ada(seri(t)), isNot(contains(JenisKondisi.uptrend)));
    });
    test('puncak sama tinggi bukan HH (ambang)', () {
      final t = [...naik]
        ..[5] = (56, 125.0)
        ..[6] = (66, 114.0)
        ..[7] = (69, 118.0);
      expect(ada(seri(t)), isNot(contains(JenisKondisi.uptrend)));
    });
    test('lembah terakhir lebih rendah: tidak tampil', () {
      final t = [...naik]..[6] = (66, 105.0);
      expect(ada(seri(t)), isNot(contains(JenisKondisi.uptrend)));
    });
    test('downtrend = cermin', () {
      final k = cari(seri(cermin(naik)), JenisKondisi.downtrend)!;
      expect(k.keyakinan, KeyakinanPola.tinggi);
      expect(k.arah, ArahKondisi.turun);
      expect(ada(seri(cermin(naik))), isNot(contains(JenisKondisi.uptrend)));
    });
  });

  group('pullback', () {
    const dasar = [
      (0, 90.0),
      (12, 110.0),
      (22, 100.0),
      (34, 125.0),
      (44, 112.0),
      (56, 140.0),
      (64, 126.0),
    ];
    test('turun lebih dari satu ATR dari puncak: cocok', () {
      final b = seri([...dasar, (69, 130.0)]);
      expect(ada(b), contains(JenisKondisi.pullback));
      expect(cari(b, JenisKondisi.pullback)!.arah, ArahKondisi.naik);
    });
    test('turun kurang dari satu ATR: tidak tampil', () {
      final b = seri([...dasar.take(6), (64, 139.0), (69, 139.5)]);
      expect(ada(b), isNot(contains(JenisKondisi.pullback)));
    });
    test('struktur sebelumnya turun: tidak tampil', () {
      final t = [
        (0, 90.0),
        (12, 130.0),
        (22, 100.0),
        (34, 125.0),
        (44, 95.0),
        (56, 120.0),
        (64, 106.0),
        (69, 110.0),
      ];
      expect(ada(seri(t)), isNot(contains(JenisKondisi.pullback)));
    });
  });

  group('breakout', () {
    // Pivot tinggi 110 di bar 15; tembus 110 di bar 68.
    List<PriceBar> uji(double akhir, {int volume = 3000, double? sebelum}) =>
        seri(
          [
            (0, 100.0),
            (15, 110.0),
            (25, 100.0),
            (46, 100.0),
            (67, sebelum ?? 109.0),
            (68, akhir),
            (69, akhir + 0.5),
          ],
          volume: {68: volume},
        );
    test('menembus level support dalam 3 bar: cocok', () {
      final k = cari(uji(111.0), JenisKondisi.breakout)!;
      expect(k.keyakinan, KeyakinanPola.tinggi);
      expect(ukuran(k, KunciUkuran.levelTembus).nilai, 110.0);
      expect(ukuran(k, KunciUkuran.akhirPola).barLalu, 1);
    });
    test('volume biasa: sedang, masih tampil', () {
      final k = cari(uji(111.0, volume: 1000), JenisKondisi.breakout)!;
      expect(k.keyakinan, KeyakinanPola.sedang);
    });
    test('close tepat di level tidak menembus (ambang)', () {
      expect(ada(uji(110.0)), isNot(contains(JenisKondisi.breakout)));
    });
    test('level di atas harga (resist) bukan breakout', () {
      expect(
        ada(uji(109.5, sebelum: 108.0)),
        isNot(contains(JenisKondisi.breakout)),
      );
    });
    test('tembus lebih dari 3 bar lalu: tidak terdeteksi', () {
      final b = seri([
        (0, 100.0),
        (15, 110.0),
        (25, 100.0),
        (46, 100.0),
        (64, 109.0),
        (65, 111.0),
        (69, 112.0),
      ]);
      expect(ada(b), isNot(contains(JenisKondisi.breakout)));
    });
  });

  group('gap', () {
    List<PriceBar> datar([int n = 70]) =>
        berentang([for (var i = 0; i < n; i++) 100.0]);
    List<PriceBar> dengan(int i, double tutup) {
      final b = datar();
      b[i] = bar(i, tutup, open: tutup, high: tutup + 0.5, low: tutup - 0.5);
      return b;
    }

    test('celah naik 2,0 (ATR 1): cocok, tinggi', () {
      // Low 102,5 di atas high 100,5 bar sebelumnya.
      final b = dengan(65, 103.0);
      for (var i = 66; i < 70; i++) {
        b[i] = bar(i, 103.0, open: 103.0, high: 103.5, low: 102.5);
      }
      final k = cari(b, JenisKondisi.gap)!;
      expect(k.keyakinan, KeyakinanPola.tinggi);
      expect(k.arah, ArahKondisi.netral);
      expect(ukuran(k, KunciUkuran.besarCelahPersen).arah, ArahKondisi.naik);
      expect(ukuran(k, KunciUkuran.akhirPola).barLalu, 4);
    });
    test('celah turun', () {
      final b = datar();
      for (var i = 65; i < 70; i++) {
        b[i] = bar(i, 97.0, open: 97.0, high: 97.5, low: 96.5);
      }
      final k = cari(b, JenisKondisi.gap)!;
      expect(ukuran(k, KunciUkuran.besarCelahPersen).arah, ArahKondisi.turun);
    });
    test('low tepat di high sebelumnya bukan celah (ambang)', () {
      final b = datar();
      b[69] = bar(69, 101.0, open: 101.0, high: 101.5, low: 100.5);
      expect(ada(b), isNot(contains(JenisKondisi.gap)));
    });
    test('celah di bar ke-6 dari akhir tidak dihitung', () {
      final b = datar();
      for (var i = 64; i < 70; i++) {
        b[i] = bar(i, 103.0, open: 103.0, high: 103.5, low: 102.5);
      }
      expect(ada(b), isNot(contains(JenisKondisi.gap)));
    });
    test('celah sudah tertutup: sedang', () {
      final b = datar();
      for (var i = 65; i < 70; i++) {
        b[i] = bar(i, 103.0, open: 103.0, high: 103.5, low: 102.5);
      }
      b[68] = bar(68, 101.0, open: 103.0, high: 103.5, low: 100.0);
      expect(cari(b, JenisKondisi.gap)!.keyakinan, KeyakinanPola.sedang);
    });
    test('celah kecil terhadap ATR: sedang', () {
      final b = datar();
      for (var i = 69; i < 70; i++) {
        b[i] = bar(i, 101.2, open: 101.2, high: 101.7, low: 100.7);
      }
      // Celah 0,2 < 0,5 ATR.
      expect(cari(b, JenisKondisi.gap)!.keyakinan, KeyakinanPola.sedang);
    });
  });

  group('puncak dan dasar', () {
    test('double top 3/4 atau lebih: cocok', () {
      final k = cari(seri(puncakGanda()), JenisKondisi.doubleTop)!;
      expect(k.arah, ArahKondisi.turun);
      expect(k.slug, 'double-top');
      expect(k.overlay.lingkaran.length, 2);
    });
    test('puncak kedua 1,9% di atas: cocok; 2,2%: tidak', () {
      expect(
        ada(seri(puncakGanda(puncak2: 101.9))),
        contains(JenisKondisi.doubleTop),
      );
      expect(
        ada(seri(puncakGanda(puncak2: 102.4))),
        isNot(contains(JenisKondisi.doubleTop)),
      );
    });
    test('lembah tepat 3% di bawah rata-rata: cocok; 2,9%: tidak', () {
      expect(
        ada(seri(puncakGanda(lembah: 97))),
        contains(JenisKondisi.doubleTop),
      );
      expect(
        ada(seri(puncakGanda(lembah: 97.1))),
        isNot(contains(JenisKondisi.doubleTop)),
      );
    });
    test('jarak puncak 4 bar: sedang (syarat non-inti gagal)', () {
      final k = cari(
        seri(puncakGanda(jarak: 4, lembah: 90)),
        JenisKondisi.doubleTop,
      )!;
      expect(k.keyakinan, KeyakinanPola.sedang);
    });
    test('close di atas puncak terendah: sedang', () {
      final t = puncakGanda()..removeLast();
      final b = seri([...t, (69, 100.5)]);
      expect(cari(b, JenisKondisi.doubleTop)!.keyakinan, KeyakinanPola.sedang);
    });
    test('puncak lebih tinggi di antara dua puncak membatalkan', () {
      final t = [
        (0, 80.0),
        (12, 100.0),
        (18, 90.0),
        (26, 110.0),
        (34, 90.0),
        (42, 100.0),
        (56, 80.0),
        (69, 80.0),
      ];
      expect(ada(seri(t)), isNot(contains(JenisKondisi.doubleTop)));
    });
    test('pivot kecil di antara puncak dilewati', () {
      final t = [
        (0, 80.0),
        (12, 100.0),
        (19, 88.0),
        (26, 95.0),
        (33, 90.0),
        (40, 100.5),
        (54, 80.0),
        (69, 80.0),
      ];
      final k = cari(seri(t), JenisKondisi.doubleTop)!;
      expect(k.overlay.lingkaran.map((p) => p.i), [12, 40]);
    });
    test('triple top: tiga puncak 100, dua lembah 90', () {
      final t = [
        (0, 80.0),
        (12, 100.0),
        (20, 90.0),
        (28, 100.0),
        (36, 90.0),
        (44, 100.0),
        (58, 80.0),
        (69, 80.0),
      ];
      final k = cari(seri(t), JenisKondisi.tripleTop)!;
      expect(k.keyakinan, KeyakinanPola.tinggi);
      expect(k.overlay.lingkaran.length, 3);
      // Puncak ketiga 103: tidak sejajar.
      final t2 = [...t]..[5] = (44, 103.0);
      expect(ada(seri(t2)), isNot(contains(JenisKondisi.tripleTop)));
    });
    test('double bottom dan triple bottom = cermin, arah naik', () {
      final t = puncakGanda();
      final k = cari(seri(cermin(t)), JenisKondisi.doubleBottom)!;
      expect(k.arah, ArahKondisi.naik);
      expect(k.slug, 'double-bottom');
      final t3 = [
        (0, 120.0),
        (12, 100.0),
        (20, 110.0),
        (28, 100.0),
        (36, 110.0),
        (44, 100.0),
        (58, 120.0),
        (69, 120.0),
      ];
      expect(
        cari(seri(t3), JenisKondisi.tripleBottom)!.keyakinan,
        KeyakinanPola.tinggi,
      );
    });
  });

  group('kategori', () {
    test('59 bar kurang, 60 bar dinilai', () {
      final b = seri([(0, 100.0), (59, 100.0)]);
      expect(
        hitungKategoriBentukHarga(
          b.take(59).toList(),
          srDari(b.take(59).toList()),
        ),
        const DataKurang(KategoriTeknikal.bentukHarga, butuh: 60, punya: 59),
      );
      expect(
        hitungKategoriBentukHarga(b, srDari(b)),
        const TidakAda(KategoriTeknikal.bentukHarga),
      );
    });
    test('uptrend saja: arah kategori naik', () {
      final b = seri(naik);
      final h = hitungKategoriBentukHarga(b, srDari(b)) as Cocok;
      expect(h.kondisi.map((k) => k.jenis), contains(JenisKondisi.uptrend));
      expect(h.kondisi.length, lessThanOrEqualTo(3));
    });
    test('arah campuran menjadi netral', () {
      final b = seri(puncakGanda());
      final h = hitungKategoriBentukHarga(b, srDari(b)) as Cocok;
      final arah = h.kondisi.map((k) => k.arah).toSet();
      expect(
        h.arahKategori,
        arah.length == 1 ? arah.single : ArahKondisi.netral,
      );
    });
    test('bagian S/R yang dibagi: breakout memakai hasil yang diberikan', () {
      final b = seri([
        (0, 100.0),
        (15, 110.0),
        (25, 100.0),
        (46, 100.0),
        (67, 109.0),
        (68, 111.0),
        (69, 111.5),
      ]);
      // S/R kosong (level tidak ada di daftar): tidak terdeteksi.
      expect(
        bentukTerdeteksi(
          b,
          const HasilSr(support: [], resist: []),
        ).map((k) => k.jenis),
        isNot(contains(JenisKondisi.breakout)),
      );
      expect(ada(b), contains(JenisKondisi.breakout));
    });
  });

  group('fixture edukasi (contoh_chart.json)', () {
    final halaman = uraiHalamanContoh(
      File(SubTabTeknikal.chart.jalurAset).readAsStringSync(),
      berkas: SubTabTeknikal.chart.berkas,
      harapan: SubTabTeknikal.chart,
    );

    List<PriceBar> dariKartu(KartuContoh k, int akhir) => [
      for (final (i, b) in k.bar.indexed.take(akhir + 1))
        bar(
          i,
          b.c,
          open: b.o,
          high: b.h,
          low: b.l,
          volume: (b.v * 1e6).round(),
        ),
    ];

    // Bar sampai akhir peristiwa (bar sesudahnya dibuang), disetujui Ikhsan
    // 2 Des 2026 (pilihan A). Titik potong: uptrend 53 (pivot rendah bar 50
    // terkonfirmasi), breakout 45 (bar tembus), gap 31, pullback 39 (label
    // "uji"), puncak dan dasar = pivot terakhir + 3 (pivot double-top di bar
    // 39 walau label kartu di bar 37). Downtrend memakai seluruh deret.
    const potong = <String, (JenisKondisi, int)>{
      'uptrend': (JenisKondisi.uptrend, 53),
      'downtrend': (JenisKondisi.downtrend, 59),
      'pullback': (JenisKondisi.pullback, 39),
      'breakout': (JenisKondisi.breakout, 45),
      'gap': (JenisKondisi.gap, 31),
      'double-top': (JenisKondisi.doubleTop, 42),
      'double-bottom': (JenisKondisi.doubleBottom, 42),
      'triple-top': (JenisKondisi.tripleTop, 42),
      'triple-bottom': (JenisKondisi.tripleBottom, 41),
    };

    for (final e in potong.entries) {
      test(e.key, () {
        final kartu = halaman.kartu.singleWhere((k) => k.id == e.key);
        final b = dariKartu(kartu, e.value.$2);
        final hasil = bentukTerdeteksi(b, srDari(b));
        expect(
          hasil.map((k) => k.jenis),
          contains(e.value.$1),
          reason: 'syarat: ${syaratBentuk(b, srDari(b), e.value.$1)}',
        );
        // ignore: avoid_print
        print(
          '${e.key}@${e.value.$2}: '
          '${[for (final k in hasil) '${k.slug}/${k.keyakinan!.name}'].join(', ')}',
        );
      });
    }

    test('matriks silang seluruh deret (laporan, tanpa memaksa nol)', () {
      final sb = StringBuffer();
      for (final k in halaman.kartu) {
        final b = dariKartu(k, k.bar.length - 1);
        final hasil = bentukTerdeteksi(b, srDari(b));
        sb.writeln(
          '${k.id}: ${[for (final h in hasil) '${h.slug}/${h.keyakinan!.name}'].join(', ')}',
        );
      }
      // ignore: avoid_print
      print(sb);
    });
  });
}

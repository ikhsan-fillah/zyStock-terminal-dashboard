import 'dart:math' as math;

import 'package:flutter_test/flutter_test.dart';
import 'package:zystock/core/indikator/indikator.dart';
import 'package:zystock/data/models/price_bar.dart';
import 'package:zystock/features/teknikal_saham/domain/aturan_umum.dart';
import 'package:zystock/features/teknikal_saham/domain/bantu_deret.dart';
import 'package:zystock/features/teknikal_saham/domain/kategori_indikator.dart';
import 'package:zystock/features/teknikal_saham/domain/model_hasil.dart';

import 'bantu_bar.dart';

/// Deret bergelombang yang naik pelan: semua indikator terdefinisi.
final gelombang = [
  for (var i = 0; i < 120; i++) 1000 + i * 2 + 40 * math.sin(i / 4),
];

HasilKategori sr(List<PriceBar> b) => hitungKategoriSr(b, srDari(b));

Cocok cocok(HasilKategori h) => h as Cocok;

void main() {
  group('kecukupan data tiap kategori', () {
    final fungsi = <KategoriTeknikal, HasilKategori Function(List<PriceBar>)>{
      KategoriTeknikal.stochRsi: hitungKategoriStochRsi,
      KategoriTeknikal.macd: hitungKategoriMacd,
      KategoriTeknikal.ma: hitungKategoriMa,
      KategoriTeknikal.bollinger: hitungKategoriBollinger,
      KategoriTeknikal.srPivot: sr,
      KategoriTeknikal.fibo: hitungKategoriFibo,
      KategoriTeknikal.volumeAtr: hitungKategoriVolumeAtr,
    };
    for (final MapEntry(key: kategori, value: f) in fungsi.entries) {
      test('${kategori.name}: minimum - 1 kurang, minimum tidak', () {
        final min = barMinimum[kategori]!;
        expect(
          f(dariTutup(gelombang.take(min - 1))),
          DataKurang(kategori, butuh: min, punya: min - 1),
        );
        expect(f(dariTutup(gelombang.take(min))), isNot(isA<DataKurang>()));
        expect(f(const []), isA<DataKurang>());
      });
    }
  });

  group('persilangan', () {
    final nol = List<double?>.filled(8, 0);
    ({int barLalu, bool keAtas})? cari(List<double?> a) =>
        persilanganTerakhir(a, nol, 5);

    test('di dalam dan di tepi jendela 5 bar', () {
      expect(cari([-1, -1, -1, -1, -1, -1, -1, 1]), (barLalu: 0, keAtas: true));
      expect(cari([1, 1, 1, -1, -1, -1, -1, -1]), (barLalu: 4, keAtas: false));
      // Lima bar lalu: di luar jendela.
      expect(cari([1, 1, -1, -1, -1, -1, -1, -1]), isNull);
    });

    test('menyentuh lalu kembali bukan persilangan', () {
      expect(cari([1, 1, 1, 1, 1, 0, 1, 1]), isNull);
      expect(cari([1, 1, 1, 1, 1, 0, 0, -1]), (barLalu: 0, keAtas: false));
    });

    test('null memutus pencarian', () {
      expect(cari([null, null, null, null, null, null, null, 1]), isNull);
    });
  });

  group('Stoch RSI', () {
    test('zona: 80 dan 20 tepat masih tengah', () {
      expect(zonaStoch(80), JenisKondisi.stochZonaTengah);
      expect(zonaStoch(80.01), JenisKondisi.stochZonaAtas);
      expect(zonaStoch(20), JenisKondisi.stochZonaTengah);
      expect(zonaStoch(19.99), JenisKondisi.stochZonaBawah);
    });

    test('nilai sama dengan fungsi app; arah dari %K terhadap %D', () {
      final arah = <ArahKondisi>{};
      for (var n = 60; n <= 120; n++) {
        final tutup = gelombang.sublist(0, n);
        final s = stochRsi(tutup);
        final h = cocok(hitungKategoriStochRsi(dariTutup(tutup)));
        final utama = h.kondisi.first;
        expect(ukuran(utama, KunciUkuran.persenK).nilai, s.k.last);
        expect(ukuran(utama, KunciUkuran.persenD).nilai, s.d.last);
        final t = tanda(s.k.last! - s.d.last!);
        expect(
          h.arahKategori,
          t > 0
              ? ArahKondisi.naik
              : t < 0
                  ? ArahKondisi.turun
                  : ArahKondisi.netral,
        );
        expect(h.kondisi, hasLength(2));
        expect(h.kondisi[1].jenis, zonaStoch(s.k.last!));
        arah.add(h.arahKategori);
      }
      expect(arah, containsAll([ArahKondisi.naik, ArahKondisi.turun]));
    });

    test('harga datar: tidak terdefinisi, tanpa angka pengisi', () {
      expect(
        hitungKategoriStochRsi(dariTutup(List.filled(60, 100))),
        isA<Galat>(),
      );
    });
  });

  group('MACD', () {
    test('naik makin cepat: di atas sinyal, histogram membesar', () {
      final tutup = [for (var i = 0; i < 60; i++) 1000.0 + i * i];
      final m = macd(tutup);
      final h = cocok(hitungKategoriMacd(dariTutup(tutup)));
      expect(h.arahKategori, ArahKondisi.naik);
      expect(ukuran(h.kondisi[0], KunciUkuran.macd).nilai, m.garis.last);
      expect(ukuran(h.kondisi[0], KunciUkuran.sinyal).nilai, m.sinyal.last);
      expect(
        ukuran(h.kondisi[1], KunciUkuran.histogram).nilai,
        m.histogram.last,
      );
      expect(h.kondisi.last.jenis, JenisKondisi.macdDiAtasNol);
    });

    test('turun makin cepat: arah turun', () {
      final tutup = [for (var i = 0; i < 60; i++) 9000.0 - i * i];
      final h = cocok(hitungKategoriMacd(dariTutup(tutup)));
      expect(h.arahKategori, ArahKondisi.turun);
      expect(jenisDari(h), [
        JenisKondisi.macdDiBawahSinyal,
        JenisKondisi.histogramMembesar,
        JenisKondisi.macdDiBawahNol,
      ]);
    });

    test('datar: histogram tepat nol, netral, dianggap mengecil', () {
      final h = cocok(hitungKategoriMacd(dariTutup(List.filled(60, 100))));
      expect(h.arahKategori, ArahKondisi.netral);
      expect(jenisDari(h), [
        JenisKondisi.macdSamaSinyal,
        JenisKondisi.histogramMengecil,
        JenisKondisi.macdTepatNol,
      ]);
    });
  });

  group('MA20 dan MA50', () {
    test('naik lurus: di atas keduanya, jarak persen dari MA20', () {
      final tutup = [for (var i = 0; i < 60; i++) 100.0 + i];
      final h = cocok(hitungKategoriMa(dariTutup(tutup)));
      expect(h.arahKategori, ArahKondisi.naik);
      expect(jenisDari(h), [
        JenisKondisi.diAtasKeduaMa,
        JenisKondisi.ma20DiAtasMa50,
      ]);
      final u = h.kondisi.first;
      final ma20 = sma(tutup, 20).last!;
      expect(ukuran(u, KunciUkuran.ma20).nilai, ma20);
      expect(ukuran(u, KunciUkuran.ma50).nilai, sma(tutup, 50).last);
      expect(
        ukuran(u, KunciUkuran.jarakMa20Persen).nilai,
        closeTo((159 - ma20) / ma20 * 100, 1e-9),
      );
      expect(h.kondisi[1].ukuran, isEmpty);
    });

    test('turun lurus: di bawah keduanya', () {
      final h = cocok(
        hitungKategoriMa(
          dariTutup([for (var i = 0; i < 60; i++) 200.0 - i]),
        ),
      );
      expect(h.arahKategori, ArahKondisi.turun);
      expect(h.kondisi.first.jenis, JenisKondisi.diBawahKeduaMa);
    });

    test('tepat di MA: di antara, netral', () {
      final h = cocok(hitungKategoriMa(dariTutup(List.filled(50, 100))));
      expect(h.arahKategori, ArahKondisi.netral);
      expect(jenisDari(h), [
        JenisKondisi.diAntaraMa,
        JenisKondisi.ma20SamaMa50,
      ]);
      expect(posisiMa(100, 100, 90), JenisKondisi.diAntaraMa);
    });

    test('persilangan: 9 bar lalu ditulis, 10 bar lalu tidak', () {
      // Lama turun, lalu lonjakan: MA20 melewati MA50 di bar ke-61.
      List<Ukuran> baris(int lonjakan) => cocok(
            hitungKategoriMa(
              dariTutup([
                for (var i = 0; i < 60; i++) 200.0 - i,
                for (var i = 0; i < lonjakan; i++) 400.0,
              ]),
            ),
          ).kondisi[1].ukuran;
      expect(baris(11).single.arah, ArahKondisi.naik);
      expect(baris(11).single.barLalu, 9);
      expect(baris(12), isEmpty);
    });
  });

  group('Bollinger', () {
    test('ambang %B', () {
      expect(zonaBollinger(1), JenisKondisi.bbDiAtasPitaAtas);
      expect(zonaBollinger(0.99), JenisKondisi.bbDekatPitaAtas);
      expect(zonaBollinger(0.8), JenisKondisi.bbDekatPitaAtas);
      expect(zonaBollinger(0.79), JenisKondisi.bbDekatTengah);
      expect(zonaBollinger(0.21), JenisKondisi.bbDekatTengah);
      expect(zonaBollinger(0.2), JenisKondisi.bbDekatPitaBawah);
      expect(zonaBollinger(0.01), JenisKondisi.bbDekatPitaBawah);
      expect(zonaBollinger(0), JenisKondisi.bbDiBawahPitaBawah);
    });

    test('lonjakan: di atas pita atas, arah tetap netral', () {
      final tutup = [...List.filled(19, 100.0), 130.0];
      final h = cocok(hitungKategoriBollinger(dariTutup(tutup)));
      expect(h.arahKategori, ArahKondisi.netral);
      expect(h.kondisi.single.jenis, JenisKondisi.bbDiAtasPitaAtas);
      final bb = bollinger(tutup);
      expect(
        ukuran(h.kondisi.single, KunciUkuran.pitaAtas).nilai,
        bb.atas.last,
      );
      expect(
        ukuran(h.kondisi.single, KunciUkuran.pitaBawah).nilai,
        bb.bawah.last,
      );
    });

    test('harga datar: %B tidak terdefinisi', () {
      expect(
        hitungKategoriBollinger(dariTutup(List.filled(20, 100))),
        isA<Galat>(),
      );
    });
  });

  group('S/R pivot swing', () {
    test('ada dua sisi: netral dengan level terdekat dan sentuhan', () {
      final h = cocok(
        sr(
          dariTutup(
            zigzag([
              (0, 100),
              (10, 120),
              (20, 90),
              (30, 110),
              (40, 95),
              (50, 105),
              (59, 102),
            ]),
          ),
        ),
      );
      expect(h.arahKategori, ArahKondisi.netral);
      final k = h.kondisi.single;
      expect(k.jenis, JenisKondisi.srDiAntara);
      expect(ukuran(k, KunciUkuran.resist).nilai, 105);
      expect(ukuran(k, KunciUkuran.support).nilai, 95);
      expect(ukuran(k, KunciUkuran.sentuhanSupport).nilai, 1);
      expect(
        ukuran(k, KunciUkuran.jarakResistPersen).nilai,
        closeTo(3 / 102 * 100, 1e-9),
      );
      expect(ukuran(k, KunciUkuran.jarakSupportPersen).nilai, lessThan(0));
      expect(k.overlay.level, [105, 95]);
    });

    test('di atas semua level: naik, baris resist kosong', () {
      final h = cocok(
        sr(dariTutup(zigzag([(0, 100), (10, 110), (20, 90), (59, 150)]))),
      );
      expect(h.arahKategori, ArahKondisi.naik);
      expect(h.kondisi.single.jenis, JenisKondisi.srDiAtasSemuaLevel);
      expect(ukuran(h.kondisi.single, KunciUkuran.resist).nilai, isNull);
    });

    test('di bawah semua level: turun', () {
      final h = cocok(
        sr(dariTutup(zigzag([(0, 100), (10, 90), (20, 110), (59, 50)]))),
      );
      expect(h.arahKategori, ArahKondisi.turun);
      expect(h.kondisi.single.jenis, JenisKondisi.srDiBawahSemuaLevel);
    });

    test('tanpa pivot sama sekali: TidakAda', () {
      expect(
        sr(dariTutup([for (var i = 0; i < 60; i++) 100.0 + i])),
        const TidakAda(KategoriTeknikal.srPivot),
      );
    });
  });

  group('Fibonacci', () {
    List<PriceBar> ayunan(List<(int, double)> titik) =>
        dariTutup(zigzag(titik));

    test('gerakan naik: posisi, level terdekat, dan tanggal ayunan', () {
      final b = ayunan([(0, 100), (10, 90), (30, 120), (59, 108)]);
      final h = cocok(hitungKategoriFibo(b));
      expect(h.arahKategori, ArahKondisi.netral);
      final k = h.kondisi.single;
      expect(k.jenis, JenisKondisi.fiboAntaraLevel);
      expect(ukuran(k, KunciUkuran.ayunanAwal).nilai, 90);
      expect(ukuran(k, KunciUkuran.ayunanAwal).tanggal, b[10].tradeDate);
      expect(ukuran(k, KunciUkuran.ayunanAkhir).tanggal, b[30].tradeDate);
      expect(
        ukuran(k, KunciUkuran.retracementPersen).nilai,
        closeTo(40, 1e-9),
      );
      expect(ukuran(k, KunciUkuran.batasBawahPersen).nilai, 38.2);
      expect(ukuran(k, KunciUkuran.batasAtasPersen).nilai, 50);
      expect(ukuran(k, KunciUkuran.levelTerdekatPersen).nilai, 38.2);
      expect(k.overlay.level, hasLength(7));
    });

    test('tepat di ujung awal masih pita terakhir', () {
      final k = cocok(
        hitungKategoriFibo(
          ayunan([(0, 100), (10, 90), (30, 120), (59, 90)]),
        ),
      ).kondisi.single;
      expect(k.jenis, JenisKondisi.fiboAntaraLevel);
      expect(ukuran(k, KunciUkuran.batasBawahPersen).nilai, 78.6);
      expect(ukuran(k, KunciUkuran.batasAtasPersen).nilai, 100);
    });

    test('melewati ujung gerakan: tanpa pita', () {
      final k = cocok(
        hitungKategoriFibo(
          ayunan([(0, 100), (10, 90), (30, 120), (40, 110), (59, 125)]),
        ),
      ).kondisi.single;
      expect(k.jenis, JenisKondisi.fiboLewatUjung);
      expect(ukuran(k, KunciUkuran.batasBawahPersen).nilai, isNull);
    });

    test('gerakan tepat 4% dipakai, di bawahnya TidakAda', () {
      expect(
        hitungKategoriFibo(
          ayunan([(0, 102), (10, 100), (30, 104), (59, 102)]),
        ),
        isA<Cocok>(),
      );
      expect(
        hitungKategoriFibo(
          ayunan([(0, 102), (10, 100), (30, 103.9), (59, 102)]),
        ),
        const TidakAda(KategoriTeknikal.fibo),
      );
    });

    test('tanpa pivot: cadangan rentang app tidak dipakai', () {
      expect(
        hitungKategoriFibo(
          dariTutup([for (var i = 0; i < 60; i++) 100.0 + i]),
        ),
        const TidakAda(KategoriTeknikal.fibo),
      );
    });
  });

  group('Volume dan ATR', () {
    List<PriceBar> deret(
      int? volumeAkhir, {
      int? volume = 1000,
      double open = 100,
      double close = 100,
    }) =>
        [
          for (var i = 0; i < 19; i++)
            bar(i, 100, high: 102, low: 98, volume: volume),
          bar(19, close, open: open, high: 112, low: 98, volume: volumeAkhir),
        ];

    KondisiTerdeteksi kondisi(List<PriceBar> b) =>
        cocok(hitungKategoriVolumeAtr(b)).kondisi.single;

    test('ambang 1,5 dan warna candle', () {
      expect(
        kondisiVolume(1.5, 100, 101),
        JenisKondisi.volumeTinggiCandleNaik,
      );
      expect(
        kondisiVolume(1.5, 101, 100),
        JenisKondisi.volumeTinggiCandleTurun,
      );
      expect(
        kondisiVolume(1.5, 100, 100),
        JenisKondisi.volumeTinggiTanpaArah,
      );
      expect(kondisiVolume(1.49, 100, 101), JenisKondisi.volumeBiasa);
    });

    test('volume tinggi searah candle', () {
      final naik = cocok(
        hitungKategoriVolumeAtr(deret(3000, open: 100, close: 110)),
      );
      expect(naik.arahKategori, ArahKondisi.naik);
      final turun = cocok(
        hitungKategoriVolumeAtr(deret(3000, open: 110, close: 100)),
      );
      expect(turun.arahKategori, ArahKondisi.turun);
      final biasa = cocok(
        hitungKategoriVolumeAtr(deret(1000, open: 100, close: 110)),
      );
      expect(biasa.arahKategori, ArahKondisi.netral);
    });

    test('nilai sama dengan fungsi app, tetap dalam lembar', () {
      final b = deret(3000);
      final k = kondisi(b);
      final volume = [for (final x in b) x.volume!.toDouble()];
      expect(ukuran(k, KunciUkuran.volumeLembar).nilai, 3000);
      expect(
        ukuran(k, KunciUkuran.rataVolumeLembar).nilai,
        sma(volume, 20).last,
      );
      expect(
        ukuran(k, KunciUkuran.rasioVolume).nilai,
        volumeVsRataRata(volume).last,
      );
      expect(
        ukuran(k, KunciUkuran.atr14).nilai,
        atrWilder(tinggiDari(b), rendahDari(b), tutupDari(b)).last,
      );
    });

    test('rata-rata nol: rasio kosong, volume tetap 0', () {
      final k = kondisi(deret(0, volume: 0));
      expect(k.jenis, JenisKondisi.volumeTanpaRasio);
      expect(ukuran(k, KunciUkuran.volumeLembar).nilai, 0);
      expect(ukuran(k, KunciUkuran.rataVolumeLembar).nilai, 0);
      expect(ukuran(k, KunciUkuran.rasioVolume).nilai, isNull);
    });

    test('volume tidak ada: kosong, bukan 0', () {
      final k = kondisi(deret(null));
      expect(ukuran(k, KunciUkuran.volumeLembar).nilai, isNull);
      expect(ukuran(k, KunciUkuran.rataVolumeLembar).nilai, isNull);
      expect(ukuran(k, KunciUkuran.rasioVolume).nilai, isNull);
      expect(ukuran(k, KunciUkuran.atr14).nilai, isNotNull);
    });
  });
}

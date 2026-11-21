import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:zystock/core/data_contoh/bar_contoh.dart';
import 'package:zystock/core/format/format_angka.dart';
import 'package:zystock/data/models/price_bar.dart';
import 'package:zystock/data/repositories/harga_repository_contoh.dart';
import 'package:zystock/data/repositories/providers.dart';
import 'package:zystock/features/utama/chart/data_chart.dart';
import 'package:zystock/features/utama/teknikal/data_teknikal.dart';
import 'package:zystock/features/utama/teknikal/format_teknikal.dart';

List<PriceBar> _bar(String kode, int n, {int? volumeBar}) => [
      for (final b in buatBarContoh(kode, jumlah: n))
        PriceBar(
          ticker: kode,
          tradeDate: b.tanggal,
          open: b.open,
          high: b.high,
          low: b.low,
          close: b.close,
          volume: volumeBar ?? b.volume,
        ),
    ];

ProviderContainer _wadah() {
  final c = ProviderContainer(overrides: [
    hargaRepositoryProvider.overrideWithValue(const HargaRepositoryContoh()),
  ]);
  addTearDown(c.dispose);
  return c;
}

void main() {
  group('hitungTeknikalDariBar', () {
    test('tanpa bar atau tanpa OHLC lengkap: null (panel kosong)', () {
      expect(hitungTeknikalDariBar('BBCA', []), isNull);
      expect(
        hitungTeknikalDariBar('BBCA', [
          PriceBar(ticker: 'BBCA', tradeDate: DateTime.utc(2026, 11, 17)),
        ]),
        isNull,
      );
    });

    test('bar OHLC tidak lengkap dibuang, bukan diisi', () {
      final bar = _bar('BBCA', 100);
      final rusak = [
        for (var i = 0; i < bar.length; i++)
          i == 50
              ? PriceBar(ticker: 'BBCA', tradeDate: bar[i].tradeDate)
              : bar[i],
      ];
      final h = hitungTeknikalDariBar('BBCA', rusak)!;
      expect(h.ringkasan.jumlahBar, 99);
    });

    test('volume 0 pada indeks tetap 0 (Q10, PUTUSAN 21 Nov 2026)', () {
      final h = hitungTeknikalDariBar('^JKSE', _bar('^JKSE', 60, volumeBar: 0))!;
      expect(h.volumeTerakhirLembar, 0);
      // Rata-rata 0 membuat rasio null (tidak membagi nol), tetap "-".
      expect(h.ringkasan.volumeRasio, isNull);
      expect(selVolume(h.ringkasan).teks, '-');
    });

    test('volume 0 pada saham tetap 0 (rata-rata 0 membuat rasio null)', () {
      final h = hitungTeknikalDariBar('BBCA', _bar('BBCA', 60, volumeBar: 0))!;
      expect(h.volumeTerakhirLembar, 0);
      expect(h.ringkasan.volumeRasio, isNull);
    });

    test('loncatan > 40% menghasilkan penanda dengan tanggalnya', () {
      final bar = _bar('BBCA', 60);
      final lompat = [
        for (var i = 0; i < bar.length; i++)
          i < 30
              ? bar[i]
              : PriceBar(
                  ticker: 'BBCA',
                  tradeDate: bar[i].tradeDate,
                  open: bar[i].open! * 2,
                  high: bar[i].high! * 2,
                  low: bar[i].low! * 2,
                  close: bar[i].close! * 2,
                  volume: bar[i].volume,
                ),
      ];
      final h = hitungTeknikalDariBar('BBCA', lompat)!;
      expect(h.lonjakan, isNotNull);
      expect(h.lonjakan!.indeks, 30);
      expect(h.tanggalLonjakan, bar[30].tradeDate);
    });
  });

  group('konsistensi panel dengan chart', () {
    for (final kode in ['^JKSE', 'BBCA', 'CUAN']) {
      test('$kode: RSI, MA20, MA50, MACD di panel sama dengan deret di chart',
          () async {
        final c = _wadah();
        final chart = await c.read(dataChartProvider(kode).future);
        // Provider turunan menunggu data chart, jadi tunggu dulu.
        final h = c.read(teknikalProvider(kode)).value!;
        final r = h.ringkasan;
        final akhir = chart.jumlah - 1;
        expect(r.rsi14, chart.rsi14[akhir]);
        expect(r.ma20, chart.ma20[akhir]);
        expect(r.ma50, chart.ma50[akhir]);
        expect(r.macdHistogram, chart.macdHistogram[akhir]);
        expect(r.macdGaris, chart.macdGaris[akhir]);
        expect(r.macdSinyal, chart.macdSinyal[akhir]);
        // Teks RSI sama persis dengan yang di legenda chart ("RSI 14 xx,x").
        expect(selRsi(r).teks, formatDesimal(chart.rsi14[akhir], 1));
      });
    }
  });

  group('Pemindai (150 bar) vs panel (semua bar)', () {
    test('selisih akibat jumlah bar berbeda: dicatat dan dibatasi', () async {
      final c = _wadah();
      var rsiMaks = 0.0;
      var macdMaks = 0.0;
      var tutupMa20Maks = 0.0;
      final beda = <String>[];
      for (final kode in ['^JKSE', 'BBCA', 'CUAN', 'DOOH', 'MMIX']) {
        await c.read(dataChartProvider(kode).future);
        await c.read(barPemindaiProvider(kode).future);
        final penuh = c.read(teknikalProvider(kode)).value!.ringkasan;
        final ringan = c.read(teknikalPemindaiProvider(kode)).value!.ringkasan;
        rsiMaks = [rsiMaks, (penuh.rsi14! - ringan.rsi14!).abs()]
            .reduce((a, b) => a > b ? a : b);
        macdMaks = [
          macdMaks,
          (penuh.macdHistogram! - ringan.macdHistogram!).abs(),
        ].reduce((a, b) => a > b ? a : b);
        tutupMa20Maks = [
          tutupMa20Maks,
          (penuh.tutupVsMa20Persen! - ringan.tutupVsMa20Persen!).abs(),
        ].reduce((a, b) => a > b ? a : b);
        // MA dan rasio memakai jendela tetap, jadi identik.
        expect(ringan.ma20, penuh.ma20, reason: kode);
        expect(ringan.volumeRasio, penuh.volumeRasio, reason: kode);
        for (final (nama, a, b) in [
          ('RSI', selRsi(penuh).teks, selRsi(ringan).teks),
          ('MACD', selMacd(penuh).teks, selMacd(ringan).teks),
          ('Tutup vs MA20', selTutupVsMa20(penuh).teks, selTutupVsMa20(ringan).teks),
        ]) {
          if (a != b) beda.add('$kode $nama: panel "$a" vs pemindai "$b"');
        }
      }
      debugPrint('selisih maks 150 vs semua bar: RSI ${rsiMaks.toStringAsExponential(2)}, '
          'MACD hist ${macdMaks.toStringAsExponential(2)}, '
          'tutup vs MA20 (poin persen) ${tutupMa20Maks.toStringAsExponential(2)}');
      debugPrint('teks berbeda: ${beda.isEmpty ? 'tidak ada' : beda}');
      expect(rsiMaks, lessThan(0.05));
      expect(macdMaks, lessThan(0.05));
      expect(tutupMa20Maks, 0);
    });
  });
}

import 'package:flutter_test/flutter_test.dart';
import 'package:zystock/core/chart/rentang_chart.dart';
import 'package:zystock/core/data_contoh/bar_contoh.dart';
import 'package:zystock/core/indikator/indikator.dart';
import 'package:zystock/data/models/price_bar.dart';
import 'package:zystock/features/utama/chart/data_chart.dart';
import 'package:zystock/features/utama/chart/scene_chart.dart';
import 'package:zystock/features/utama/chart/tooltip_chart.dart';
import 'package:flutter/painting.dart' show Size;

List<PriceBar> _bar(String kode, int n) => [
      for (final b in buatBarContoh(kode, jumlah: n))
        PriceBar(
          ticker: kode,
          tradeDate: b.tanggal,
          open: b.open,
          high: b.high,
          low: b.low,
          close: b.close,
          volume: b.volume,
        ),
    ];

void main() {
  group('DataChart.dari', () {
    test('semua deret indikator sejajar dengan bar', () {
      final d = DataChart.dari('BBCA', _bar('BBCA', 300));
      expect(d.jumlah, 300);
      for (final deret in [
        d.ma20,
        d.ma50,
        d.rsi14,
        d.stochK,
        d.stochD,
        d.macdGaris,
        d.macdSinyal,
        d.macdHistogram,
        d.bollingerAtas,
        d.bollingerBawah,
        d.bollingerTengah,
      ]) {
        expect(deret, hasLength(300));
      }
    });

    test('indikator dihitung di SELURUH bar (MA50 benar di tepi kiri jendela)',
        () {
      final bar = _bar('BBCA', 400);
      final d = DataChart.dari('BBCA', bar);
      final tutup = [for (final b in bar) b.close!];
      final acuan = sma(tutup, 50);
      expect(d.ma50, acuan);
      // Jendela 60H dimulai di indeks 340; MA50 di sana sudah terisi dan sama
      // dengan perhitungan atas seluruh data.
      final j = RentangChart.h60.jendela(d.jumlah);
      expect(d.ma50[j.awal], isNotNull);
      expect(d.ma50[j.awal], acuan[j.awal]);
    });

    test('bar yang OHLC-nya tidak lengkap dibuang, tanpa angka pengganti', () {
      final bar = _bar('BBCA', 100);
      final rusak = [
        for (var i = 0; i < bar.length; i++)
          i % 10 == 0
              ? PriceBar(
                  ticker: 'BBCA',
                  tradeDate: bar[i].tradeDate,
                  open: bar[i].open,
                  high: bar[i].high,
                  low: bar[i].low,
                  close: null,
                  volume: bar[i].volume,
                )
              : bar[i],
      ];
      final d = DataChart.dari('BBCA', rusak);
      expect(d.jumlah, 90);
      expect(d.bar.every((b) => b.lengkap), isTrue);
    });

    test('semua bar tidak lengkap: kosong', () {
      final d = DataChart.dari('BBCA', [
        PriceBar(ticker: 'BBCA', tradeDate: DateTime.utc(2026, 1, 1)),
      ]);
      expect(d.kosong, isTrue);
    });

    test('data pendek: indikator null, tidak melempar', () {
      final d = DataChart.dari('BBCA', _bar('BBCA', 20));
      expect(d.ma20.last, isNotNull);
      expect(d.ma50.last, isNull);
      expect(d.macdSinyal.last, isNull);
    });

    test('perubahanPersen: bar pertama null, selanjutnya tutup vs sebelumnya',
        () {
      final bar = _bar('BBCA', 5);
      final d = DataChart.dari('BBCA', bar);
      expect(d.perubahanPersen(0), isNull);
      final e = (bar[3].close! - bar[2].close!) / bar[2].close! * 100;
      expect(d.perubahanPersen(3), closeTo(e, 1e-9));
      expect(d.perubahanPersen(99), isNull);
    });
  });

  group('SceneChart', () {
    final d = DataChart.dari('BBCA', _bar('BBCA', 1300));
    const ukuran = Size(756, 392);

    test('jendela mengikuti rentang; data tidak dihitung ulang', () {
      final s60 = SceneChart.buat(
        data: d,
        rentang: RentangChart.h60,
        konfig: const KonfigChart(),
        ukuran: ukuran,
      );
      final s1y = SceneChart.buat(
        data: d,
        rentang: RentangChart.y1,
        konfig: const KonfigChart(),
        ukuran: ukuran,
      );
      expect(s60.jumlah, 60);
      expect(s60.awal, 1240);
      expect(s1y.jumlah, 250);
      expect(identical(s60.data, s1y.data), isTrue);
      expect(s60 == s1y, isFalse);
    });

    test('scene yang sama sama nilainya (painter tidak repaint tanpa sebab)',
        () {
      SceneChart buat() => SceneChart.buat(
            data: d,
            rentang: RentangChart.h90,
            konfig: const KonfigChart(),
            ukuran: ukuran,
          );
      expect(buat(), buat());
      expect(buat().hashCode, buat().hashCode);
    });

    test('rentang harga mencakup semua high dan low di jendela', () {
      final s = SceneChart.buat(
        data: d,
        rentang: RentangChart.h120,
        konfig: const KonfigChart(),
        ukuran: ukuran,
      );
      for (var i = 0; i < s.jumlah; i++) {
        final b = d.bar[s.global(i)];
        expect(s.petaHarga.tertinggi, greaterThan(b.high!));
        expect(s.petaHarga.terendah, lessThan(b.low!));
        final y = s.petaHarga.y(b.high!);
        expect(y, greaterThanOrEqualTo(s.tata.harga.atas));
        expect(y, lessThanOrEqualTo(s.tata.harga.bawah));
      }
    });

    test('hover dan painter memakai peta yang sama: x tengah menunjuk bar itu',
        () {
      final s = SceneChart.buat(
        data: d,
        rentang: RentangChart.h120,
        konfig: const KonfigChart(),
        ukuran: ukuran,
      );
      for (final i in [0, 1, 59, 118, 119]) {
        expect(s.petaX.indeksDariX(s.petaX.xTengah(i)), i);
      }
      expect(s.lebarPlot, 756 - lebarSumbuHarga);
    });

    test('area yang dimatikan tidak punya peta', () {
      final s = SceneChart.buat(
        data: d,
        rentang: RentangChart.h60,
        konfig: const KonfigChart(rsi: false, macd: false, volume: false),
        ukuran: ukuran,
      );
      expect(s.petaRsi, isNull);
      expect(s.petaMacd, isNull);
      expect(s.tata.volume, isNull);
    });

    test('yVolume: volume terbesar di puncak area, nol di dasar', () {
      final s = SceneChart.buat(
        data: d,
        rentang: RentangChart.h60,
        konfig: const KonfigChart(),
        ukuran: ukuran,
      );
      expect(s.yVolume(s.maksVolume), closeTo(s.tata.volume!.atas, 1e-9));
      expect(s.yVolume(0), closeTo(s.tata.volume!.bawah, 1e-9));
    });
  });

  group('IsiTooltip', () {
    test('tanggal, B/T/R/P, Vol lot, dan perubahan dengan ▲▼ dan tanda', () {
      final bar = [
        PriceBar(
          ticker: 'BBCA',
          tradeDate: DateTime.utc(2026, 11, 16),
          open: 9800,
          high: 9900,
          low: 9750,
          close: 9800,
          volume: 100000,
        ),
        PriceBar(
          ticker: 'BBCA',
          tradeDate: DateTime.utc(2026, 11, 17),
          open: 9800,
          high: 9950,
          low: 9775,
          close: 9875,
          volume: 1234599,
        ),
      ];
      final d = DataChart.dari('BBCA', bar);
      final isi = IsiTooltip.dari(d, 1);
      expect(isi.tanggal, 'Sel 17 Nov 2026');
      expect(isi.barisHarga, ['B 9.800   T 9.950', 'R 9.775   P 9.875']);
      expect(isi.volume, 'Vol 12.345 lot');
      expect(isi.perubahan, '▲ +0,77%');
      // Bar pertama tidak punya pembanding: "-" (bukan 0).
      expect(IsiTooltip.dari(d, 0).perubahan, '-');
    });

    test('turun memakai ▼ dan minus sebenarnya (U+2212)', () {
      final bar = [
        PriceBar(
          ticker: 'BBCA',
          tradeDate: DateTime.utc(2026, 11, 16),
          open: 100,
          high: 100,
          low: 100,
          close: 100,
          volume: 1,
        ),
        PriceBar(
          ticker: 'BBCA',
          tradeDate: DateTime.utc(2026, 11, 17),
          open: 100,
          high: 100,
          low: 98,
          close: 98,
          volume: 1,
        ),
      ];
      final isi = IsiTooltip.dari(DataChart.dari('BBCA', bar), 1);
      expect(isi.perubahan, '▼ −2,00%');
    });

    test('IHSG: harga 2 desimal dan volume 0 yang tercatat ditulis "0" (Q10)', () {
      final bar = [
        PriceBar(
          ticker: '^JKSE',
          tradeDate: DateTime.utc(2026, 11, 17),
          open: 7000.5,
          high: 7010.25,
          low: 6990,
          close: 7005.1,
          volume: 0,
        ),
      ];
      final isi = IsiTooltip.dari(DataChart.dari('^JKSE', bar), 0);
      expect(isi.barisHarga.first, 'B 7.000,50   T 7.010,25');
      expect(isi.volume, 'Vol 0 lot');
    });
  });
}

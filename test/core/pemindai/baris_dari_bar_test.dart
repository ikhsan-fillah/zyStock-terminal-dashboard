import 'package:flutter_test/flutter_test.dart';
import 'package:zystock/core/pemindai/baris_dari_bar.dart';
import 'package:zystock/data/models/price_bar.dart';

List<PriceBar> _naik(int n, {double awal = 100}) => [
  for (var i = 0; i < n; i++)
    PriceBar(
      ticker: 'TEST',
      tradeDate: DateTime.utc(2026, 1, 1).add(Duration(days: i)),
      open: awal + i,
      high: awal + i + 1,
      low: awal + i - 1,
      close: awal + i,
      volume: 1000 + i,
    ),
];

void main() {
  group('barisPemindaiDariBar', () {
    test('tanpa bar lengkap: hanya kode, semua angka null (bukan 0)', () {
      final b = barisPemindaiDariBar('AAAA', const []);
      expect(b.kode, 'AAAA');
      expect(b.tanggal, isNull);
      expect(b.tutup, isNull);
      expect(b.ubahPct, isNull);
      expect(b.stochK, isNull);
      expect(b.sinyal, isNull);
      final tanpaOhlc = barisPemindaiDariBar('AAAA', [
        PriceBar(ticker: 'AAAA', tradeDate: DateTime.utc(2026, 1, 1)),
      ]);
      expect(tanpaOhlc.tutup, isNull);
    });

    test('ubah harian dari dua tutup terakhir; tanggal dari bar terakhir', () {
      final bar = _naik(60);
      final b = barisPemindaiDariBar('TEST', bar);
      expect(b.tutup, 159);
      expect(b.ubahPct, closeTo(1 / 158 * 100, 1e-9));
      expect(b.tanggal, bar.last.tradeDate);
    });

    test('satu bar: tutup ada, ubah dan MA null', () {
      final b = barisPemindaiDariBar('TEST', _naik(1));
      expect(b.tutup, 100);
      expect(b.ubahPct, isNull);
      expect(b.vsMa20Pct, isNull);
      expect(b.vsMa50Pct, isNull);
    });

    test('naik terus: di atas MA20 dan MA50, sinyal condong naik', () {
      final b = barisPemindaiDariBar('TEST', _naik(120));
      expect(b.vsMa20Pct, greaterThan(0));
      expect(b.vsMa50Pct, greaterThan(0));
      expect(b.sinyal!.c20, 1);
      expect(b.sinyal!.m2050, 1);
      expect(b.sinyal!.adaBroker, isFalse);
    });

    test('kategori diteruskan apa adanya', () {
      expect(barisPemindaiDariBar('TEST', _naik(5)).kategori, isNull);
    });
  });
}

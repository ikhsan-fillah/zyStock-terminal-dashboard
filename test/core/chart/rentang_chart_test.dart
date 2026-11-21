import 'package:flutter_test/flutter_test.dart';
import 'package:zystock/core/chart/rentang_chart.dart';

void main() {
  group('RentangChart', () {
    test('jumlah bar dan label', () {
      expect(RentangChart.h60.jumlahBar, 60);
      expect(RentangChart.h90.jumlahBar, 90);
      expect(RentangChart.h120.jumlahBar, 120);
      expect(RentangChart.y1.jumlahBar, 250);
      expect(RentangChart.values.map((e) => e.label), [
        '60H',
        '90H',
        '120H',
        '1Y',
      ]);
    });

    test('jendela: bar terakhir sebanyak rentang', () {
      final j = RentangChart.h60.jendela(1300);
      expect(j.awal, 1240);
      expect(j.jumlah, 60);
    });

    test('jendela: data lebih sedikit dari rentang dipakai seluruhnya', () {
      final j = RentangChart.y1.jendela(80);
      expect(j.awal, 0);
      expect(j.jumlah, 80);
    });

    test('jendela: data kosong', () {
      final j = RentangChart.h60.jendela(0);
      expect(j.awal, 0);
      expect(j.jumlah, 0);
    });
  });

  group('KonfigChart', () {
    test('bawaan: lima indikator hidup, Bollinger mati', () {
      const k = KonfigChart();
      expect(k.ma20, isTrue);
      expect(k.ma50, isTrue);
      expect(k.volume, isTrue);
      expect(k.rsi, isTrue);
      expect(k.macd, isTrue);
      expect(k.bollinger, isFalse);
    });

    test('salin mengubah satu nilai dan menjaga sisanya', () {
      const k = KonfigChart();
      final b = k.salin(rsi: false);
      expect(b.rsi, isFalse);
      expect(b.ma20, isTrue);
      expect(b.macd, isTrue);
      expect(b == k, isFalse);
      expect(k.salin(), k);
      expect(k.salin().hashCode, k.hashCode);
    });
  });
}

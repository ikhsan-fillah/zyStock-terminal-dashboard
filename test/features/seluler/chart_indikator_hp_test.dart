// M5: delapan indikator, rentang, dan bawaan (MC1 sampai MC3, MC11).
import 'package:flutter_test/flutter_test.dart';
import 'package:zystock/core/chart/rentang_chart.dart';
import 'package:zystock/core/chart/tata_letak_chart.dart';
import 'package:zystock/features/seluler/data_detail.dart';
import 'package:zystock/features/seluler/kartu_chart.dart';
import 'package:zystock/features/seluler/layar_chart_penuh.dart';

void main() {
  test('MC2: bawaan semua menyala kecuali Bollinger dan Fibo', () {
    const k = konfigAwalHp;
    expect(
      [k.ma20, k.ma50, k.sr, k.volume, k.rsi, k.macd],
      everyElement(isTrue),
    );
    expect([k.bollinger, k.fibo, k.gap], everyElement(isFalse));
  });

  test('MC1: delapan tombol, tiap tombol membalik satu indikator', () {
    final t = tombolIndikatorHp(konfigAwalHp);
    expect(
      [for (final (nama, _, _) in t) nama],
      [
        'MA20',
        'MA50',
        'Bollinger',
        'S/R',
        'Fibo',
        'Volume',
        'Stoch RSI',
        'MACD',
      ],
    );
    for (final (nama, nyala, baru) in t) {
      expect(baru, isNot(konfigAwalHp), reason: nama);
      final balik = tombolIndikatorHp(
        baru,
      ).firstWhere((x) => x.$1 == nama);
      expect(balik.$2, !nyala, reason: nama);
      expect(balik.$3, konfigAwalHp, reason: nama);
    }
  });

  test('MC3: rentang kartu dan chart penuh', () {
    expect([for (final (_, n) in rentangKartuHp) n], [30, 60, 90, 120]);
    expect(
      [for (final (_, n) in rentangPenuhHp) n],
      [30, 60, 90, 120, 250],
    );
  });

  test('bidang harga tidak menyusut saat semua bidang menyala', () {
    double harga(KonfigChart k) => TataLetakChart.hitung(
      tinggi: tinggiChartKartu(k),
      volume: k.volume,
      rsi: k.rsi,
      macd: k.macd,
    ).harga.tinggi;
    const polos = KonfigChart(volume: false, rsi: false, macd: false);
    expect(harga(konfigAwalHp), greaterThanOrEqualTo(harga(polos) - 3));
  });
}

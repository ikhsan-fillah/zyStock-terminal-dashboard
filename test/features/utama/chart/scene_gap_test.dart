import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:zystock/core/chart/rentang_chart.dart';
import 'package:zystock/data/models/price_bar.dart';
import 'package:zystock/features/utama/chart/data_chart.dart';
import 'package:zystock/features/utama/chart/scene_chart.dart';

PriceBar _bar(int i, double o, double h, double l, double c) => PriceBar(
  ticker: 'TEST',
  tradeDate: DateTime(2026, 1, 1 + i),
  open: o,
  high: h,
  low: l,
  close: c,
  volume: 1000,
);

/// 30 bar datar di sekitar 100, lalu loncat ke 110 (gap naik 4,9%), lalu
/// bergerak di 110 sampai 112 tanpa kembali ke zona gap (101..105).
List<PriceBar> _contoh({bool tutupGap = false}) => [
  for (var i = 0; i < 30; i++) _bar(i, 100, 101, 99, 100),
  _bar(30, 106, 110, 105, 109),
  for (var i = 31; i < 40; i++) _bar(i, 110, 112, 108, 111),
  if (tutupGap) _bar(40, 108, 109, 100, 101),
];

SceneChart _scene(DataChart d, KonfigChart k, {int jumlahBar = 40}) =>
    SceneChart.buat(
      data: d,
      rentang: RentangChart.h90,
      konfig: k,
      ukuran: const Size(956, 700),
      jumlahBar: jumlahBar,
    );

void main() {
  test('tombol Gap mati: scene tidak membawa gap', () {
    final d = DataChart.dari('TEST', _contoh());
    expect(_scene(d, const KonfigChart()).gap, isNull);
  });

  test('tombol Gap menyala: gap yang belum tertutup ikut, zonanya benar', () {
    final d = DataChart.dari('TEST', _contoh());
    final g = _scene(d, const KonfigChart(gap: true)).gap!;
    expect(g, hasLength(1));
    expect(g.single.naik, isTrue);
    expect(g.single.bawah, 101);
    expect(g.single.atas, 105);
    expect(g.single.indeks, 30);
  });

  test('gap yang sudah ditutup bar sesudahnya tidak digambar', () {
    final d = DataChart.dari('TEST', _contoh(tutupGap: true));
    expect(_scene(d, const KonfigChart(gap: true)).gap, isEmpty);
  });

  test('gap lebih lama dari jendela tetap ikut (indeks global dipertahankan)', () {
    final d = DataChart.dari('TEST', _contoh());
    // Jendela hanya 5 bar terakhir; gap dibuka di indeks 30 (sebelum jendela).
    final s = _scene(d, const KonfigChart(gap: true), jumlahBar: 5);
    expect(s.awal, 35);
    expect(s.gap!.single.indeks, 30);
  });

  test('jendela digeser: gap dihitung hanya sampai ujung jendela', () {
    final d = DataChart.dari('TEST', _contoh(tutupGap: true));
    // Tanpa geser, bar ke-41 sudah menutup gap. Dengan geser 1 bar, bar itu
    // disembunyikan dan gap masih terbuka (tidak memakai masa depan).
    final s = SceneChart.buat(
      data: d,
      rentang: RentangChart.h90,
      konfig: const KonfigChart(gap: true),
      ukuran: const Size(956, 700),
      jumlahBar: 20,
      geser: 1,
    );
    expect(s.gap, hasLength(1));
  });

  test('KonfigChart: gap ikut salin, sama, dan hash', () {
    const a = KonfigChart(gap: true);
    expect(a.salin(gap: false).gap, isFalse);
    expect(a == const KonfigChart(gap: true), isTrue);
    expect(a == const KonfigChart(), isFalse);
    expect(a.hashCode == const KonfigChart(gap: true).hashCode, isTrue);
  });
}

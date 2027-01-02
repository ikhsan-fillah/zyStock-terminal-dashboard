// Tahap T5: bar hari ini di chart Detail (LB4, LB8, HS13d, SG10).
// Dijalankan di Z1.
import 'dart:ui' as ui;

import 'package:flutter_test/flutter_test.dart';
import 'package:zystock/core/chart/rentang_chart.dart';
import 'package:zystock/data/models/price_bar.dart';
import 'package:zystock/features/utama/chart/data_chart.dart';
import 'package:zystock/features/utama/chart/painter_chart.dart';
import 'package:zystock/features/utama/chart/scene_chart.dart';

List<PriceBar> _bar(int n) => [
  for (var i = 0; i < n; i++)
    PriceBar(
      ticker: 'UNVR',
      tradeDate: DateTime.utc(2026, 1, 1).add(Duration(days: i)),
      open: 1000 + i % 7 * 10,
      high: 1100 + i % 11 * 10,
      low: 900 + i % 5 * 10,
      close: 1000 + i % 9 * 10,
      volume: 1000 + i,
    ),
];

SceneChart _scene(DataChart d, {double lebar = 900}) => SceneChart.buat(
  data: d,
  rentang: RentangChart.h90,
  konfig: const KonfigChart(sr: true, fibo: true, gap: true),
  ukuran: ui.Size(lebar, 500),
);

void main() {
  final semua = _bar(200);
  final tutup = DataChart.dari('UNVR', semua.sublist(0, 199));
  final siang = DataChart.dari('UNVR', semua, adaHariIni: true);

  test('tanpa bar hari ini sama seperti sebelumnya', () {
    expect((tutup.adaHariIni, tutup.jumlahTutup), (false, tutup.jumlah));
    expect(_scene(tutup).kolomHariIni, isNull);
  });

  test('S/R, Fibo, dan Gap dari penutupan', () {
    final b = _scene(siang);
    expect(siang.gap.length, tutup.gap.length);
    final n = b.jumlah;
    final sa = srJendelaChart(tutup, awal: b.awal, jumlah: n - 1);
    final sb = srJendelaChart(siang, awal: b.awal, jumlah: n);
    expect(
      [for (final l in sb.support) l.harga],
      [for (final l in sa.support) l.harga],
    );
    expect(
      [for (final l in sb.resist) l.harga],
      [for (final l in sa.resist) l.harga],
    );
    expect(b.kolomHariIni, b.jumlah - 1);
  });

  test('melukis tanpa galat pada tiga lebar', () {
    for (final lebar in [1080.0, 1280.0, 1920.0]) {
      final s = _scene(siang, lebar: lebar);
      final c = ui.Canvas(ui.PictureRecorder());
      for (final p in [PainterHarga(s), PainterVolume(s), PainterMacd(s)]) {
        p.paint(c, s.ukuran);
      }
    }
  });
}

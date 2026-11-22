import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:zystock/core/chart/rentang_chart.dart';
import 'package:zystock/data/repositories/harga_repository_contoh.dart';
import 'package:zystock/features/utama/chart/data_chart.dart';
import 'package:zystock/features/utama/chart/scene_chart.dart';

Future<DataChart> _data() async => DataChart.dari(
  'BBCA',
  await const HargaRepositoryContoh().bar('BBCA', jumlah: 1300),
);

SceneChart _scene(DataChart d, int jumlahBar, KonfigChart k) => SceneChart.buat(
  data: d,
  rentang: RentangChart.h90,
  konfig: k,
  ukuran: const Size(956, 700),
  jumlahBar: jumlahBar,
);

void main() {
  test(
    'level S/R sama untuk jendela 30 dan 140 hari (tidak bergantung zoom)',
    () async {
      final d = await _data();
      const k = KonfigChart(sr: true);
      final a = _scene(d, 30, k).sr!;
      final b = _scene(d, 140, k).sr!;
      List<(double, int)> ringkas(List<dynamic> l) => [
        for (final x in l) (x.harga as double, x.sentuhan as int),
      ];
      expect(ringkas(a.support), ringkas(b.support));
      expect(ringkas(a.resist), ringkas(b.resist));
      expect(a.support.length + a.resist.length, greaterThan(0));
      expect(a.support.length, lessThanOrEqualTo(3));
      expect(a.resist.length, lessThanOrEqualTo(3));
    },
  );

  test('S/R dan Fibo mati: scene tidak membawa hasilnya', () async {
    final d = await _data();
    final s = _scene(d, 90, const KonfigChart());
    expect(s.sr, isNull);
    expect(s.fibo, isNull);
  });

  test(
    'Fibo dihitung dari jendela terlihat dan indeksnya relatif jendela',
    () async {
      final d = await _data();
      final s = _scene(d, 60, const KonfigChart(fibo: true));
      final f = s.fibo;
      expect(f, isNotNull);
      expect(f!.indeksAwal, inInclusiveRange(0, s.jumlah - 1));
      expect(f.indeksAkhir, inInclusiveRange(0, s.jumlah - 1));
      expect(f.level, hasLength(7));
    },
  );

  test('jumlahBar lebih besar dari data: seluruh data dipakai', () async {
    final d = await _data();
    final s = _scene(d, 5000, const KonfigChart());
    expect(s.awal, 0);
    expect(s.jumlah, d.jumlah);
  });
}

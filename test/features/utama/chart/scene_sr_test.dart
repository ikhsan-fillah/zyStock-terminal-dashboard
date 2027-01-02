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
    'S/R mengikuti jendela: zoom out menambah level jauh, level tetap di dalam rentang jendela',
    () async {
      final d = await _data();
      const k = KonfigChart(sr: true);
      final kecil = _scene(d, 30, k);
      final besar = _scene(d, 140, k);
      List<(double, int)> ringkas(List<dynamic> l) => [
        for (final x in l) (x.harga as double, x.sentuhan as int),
      ];
      // Jendela berbeda, jadi hasilnya berbeda.
      expect(
        ringkas(kecil.sr!.resist) == ringkas(besar.sr!.resist) &&
            ringkas(kecil.sr!.support) == ringkas(besar.sr!.support),
        isFalse,
      );
      for (final s in [kecil, besar]) {
        final hi = [for (var i = s.awal; i < s.awal + s.jumlah; i++) d.bar[i].high!]
            .reduce((a, b) => a > b ? a : b);
        final lo = [for (var i = s.awal; i < s.awal + s.jumlah; i++) d.bar[i].low!]
            .reduce((a, b) => a < b ? a : b);
        for (final l in [...s.sr!.support, ...s.sr!.resist]) {
          expect(l.harga, inInclusiveRange(lo, hi));
        }
        expect(s.sr!.support.length, lessThanOrEqualTo(maksLevelSrChart));
        expect(s.sr!.resist.length, lessThanOrEqualTo(maksLevelSrChart));
      }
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

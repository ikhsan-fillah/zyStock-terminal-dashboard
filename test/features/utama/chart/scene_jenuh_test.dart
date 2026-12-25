/// JB14: geometri garis support dan penanda jenuh bawah di `SceneChart`.
library;

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:zystock/core/chart/garis_jenuh.dart';
import 'package:zystock/core/chart/rentang_chart.dart';
import 'package:zystock/core/pemindai/jenuh_bawah.dart';
import 'package:zystock/data/models/price_bar.dart';
import 'package:zystock/features/utama/chart/data_chart.dart';
import 'package:zystock/features/utama/chart/scene_chart.dart';

DateTime _tgl(int i) => DateTime.utc(2026, 1, 1).add(Duration(days: i));

/// [n] bar datar di 110 (high 112, low 108), kecuali tutup terakhir [akhir].
DataChart _data({int n = 100, double akhir = 110}) => DataChart.dari('BBCA', [
  for (var i = 0; i < n; i++)
    PriceBar(
      ticker: 'BBCA',
      tradeDate: _tgl(i),
      open: 110,
      high: i == 0 ? 130 : (i == n - 1 && akhir > 112 ? akhir : 112),
      low: i == n - 1 && akhir < 108 ? akhir : 108,
      close: i == n - 1 ? akhir : 110,
      volume: 1000,
    ),
]);

const _nilai = NilaiJenuh(
  tutup: 110,
  stochK: null,
  hist: null,
  hist1: null,
  hist2: null,
  hn: null,
  p10: null,
  supportCalon: null,
  highSebelum: null,
  volume: null,
  volumeRata: null,
);

HariJenuh _hari(int i, KondisiJenuh? k, double? support, {int umur = 1}) =>
    HariJenuh(
      tanggal: _tgl(i),
      tutup: 110,
      kondisi: k,
      mulai: null,
      umurBar: umur,
      support: support,
      tanggalPantau: null,
      syaratPantau: const SyaratPantau(
        stoch: false,
        histogram: false,
        support: false,
      ),
      syaratBerbalik: const SyaratBerbalik(
        momentum: false,
        harga: false,
        volume: false,
      ),
      nilai: _nilai,
      nilaiPantau: null,
      nilaiBerbalik: _nilai,
      nilaiRata20: null,
    );

/// Kondisi [k] pada bar [awal] sampai [akhir] dari [n] bar.
JenuhChart _jenuh(
  DataChart d,
  int awal,
  int akhir,
  double support, {
  KondisiJenuh k = KondisiJenuh.pantau,
}) => JenuhChart.susun(
  [
    for (var i = 0; i < d.jumlah; i++)
      i >= awal && i <= akhir
          ? _hari(i, k, support, umur: i - awal)
          : _hari(i, null, null),
  ],
  [for (final b in d.bar) b.tradeDate],
);

SceneChart _scene(
  DataChart d, {
  JenuhChart? jenuh,
  int jumlahBar = 50,
  int geser = 0,
  KonfigChart konfig = const KonfigChart(ma20: false, ma50: false),
}) => SceneChart.buat(
  data: d,
  rentang: RentangChart.h90,
  konfig: konfig,
  ukuran: const Size(1064, 700),
  jumlahBar: jumlahBar,
  geser: geser,
  jenuh: jenuh,
);

void main() {
  const slot = 20.0; // lebar plot 1000 untuk 50 bar

  test('tanpa jenuh (bawaan) tidak ada garis, penanda, atau tag', () {
    final s = _scene(_data());
    expect(s.jenuh, isNull);
    expect(s.garisJenuh, isEmpty);
    expect(s.tandaJenuh, isEmpty);
    expect(s.tagJenuh, isNull);
  });

  test('garis hanya sepanjang hari kondisi berlaku; yang sudah lewat tanpa '
      'tag', () {
    final d = _data();
    final s = _scene(d, jenuh: _jenuh(d, 60, 63, 109));
    final g = s.garisJenuh.single;
    expect(g.x1, closeTo(10 * slot, 1e-9));
    expect(g.x2, closeTo(14 * slot, 1e-9));
    expect(g.y, s.petaHarga.y(109));
    expect(s.tandaJenuh.single.x, closeTo(10.5 * slot, 1e-9));
    expect(s.tagJenuh, isNull);
  });

  test('zoom dan geser: potongan mengikuti jendela', () {
    final d = _data();
    final j = _jenuh(d, 60, 99, 109);
    // Jendela 30 bar terakhir (70 sampai 99): garis memenuhi plot.
    final zoom = _scene(d, jenuh: j, jumlahBar: 30);
    expect(zoom.garisJenuh.single.x1, 0);
    expect(zoom.garisJenuh.single.x2, closeTo(zoom.lebarPlot, 1e-9));
    // Penanda di bar 60 ada di luar jendela.
    expect(zoom.tandaJenuh, isEmpty);
    expect(zoom.tagJenuh, isNotNull);
    // Geser 20 bar: jendela 30 sampai 79, garis mulai di bar 60.
    final geser = _scene(d, jenuh: j, geser: 20);
    expect(geser.garisJenuh.single.x1, closeTo(30 * slot, 1e-9));
    expect(geser.garisJenuh.single.x2, closeTo(geser.lebarPlot, 1e-9));
    expect(geser.tandaJenuh.single.x, closeTo(30.5 * slot, 1e-9));
    // Ujung jendela bukan bar terakhir data: tanpa label harga.
    expect(geser.tagJenuh, isNull);
    // Seluruhnya di luar jendela.
    expect(_scene(d, jenuh: j, geser: 45).garisJenuh, isEmpty);
  });

  test('support di luar rentang sumbu tidak digambar dan tidak mengubah '
      'sumbu', () {
    final d = _data();
    final tanpa = _scene(d);
    final s = _scene(d, jenuh: _jenuh(d, 60, 99, 50));
    expect(s.petaHarga.terendah, tanpa.petaHarga.terendah);
    expect(s.petaHarga.tertinggi, tanpa.petaHarga.tertinggi);
    expect(s.garisJenuh, isEmpty);
    expect(s.tagJenuh, isNull);
    // Penanda mengikuti candle, jadi tetap ada.
    expect(s.tandaJenuh, hasLength(1));
  });

  test('garis yang masih berlaku punya label harga', () {
    final d = _data();
    final s = _scene(d, jenuh: _jenuh(d, 90, 99, 108.5));
    expect(s.tagJenuh!.harga, 108.5);
    expect(s.tagJenuh!.yGaris, s.petaHarga.y(108.5));
  });

  test('label support tidak menimpa label harga terakhir', () {
    // (tutup terakhir, support): support di bawah, sama, di atas tutup, dan
    // keduanya menempel di dasar atau puncak sumbu.
    for (final (akhir, support) in [
      (110.0, 109.8),
      (110.0, 110.0),
      (110.0, 110.4),
      (108.0, 108.0),
      (104.0, 104.0),
      (104.0, 105.0),
      (140.0, 139.5),
    ]) {
      final d = _data(akhir: akhir);
      final s = _scene(d, jenuh: _jenuh(d, 90, 99, support));
      final tag = s.tagJenuh!;
      final alasan = 'tutup $akhir support $support';
      expect(
        (tag.y - s.yTagHargaTerakhir).abs(),
        greaterThanOrEqualTo(15 - 1e-9),
        reason: alasan,
      );
      final area = s.tata.harga;
      expect(
        tag.y,
        inInclusiveRange(area.atas + 7, area.bawah - 7),
        reason: alasan,
      );
    }
  });

  test('label yang jauh dari harga terakhir tetap di ketinggian garisnya', () {
    final d = _data(akhir: 124);
    final s = _scene(d, jenuh: _jenuh(d, 90, 99, 110));
    expect(s.tagJenuh!.y, closeTo(s.petaHarga.y(110), 1e-9));
  });

  test('penanda Berbalik di atas candle; Pantau dan Batal di bawah candle dan '
      'garis support', () {
    final d = _data();
    final y = _scene(d).petaHarga;
    double tanda(KondisiJenuh k, double support) =>
        _scene(d, jenuh: _jenuh(d, 70, 72, support, k: k)).tandaJenuh.single.y;
    expect(tanda(KondisiJenuh.berbalik, 108), lessThan(y.y(112)));
    expect(tanda(KondisiJenuh.pantau, 109), greaterThan(y.y(108)));
    expect(tanda(KondisiJenuh.batal, 109), greaterThan(y.y(108)));
    // Support di bawah low tetapi masih di dalam sumbu: penanda di bawah garis.
    expect(tanda(KondisiJenuh.pantau, 107.9), greaterThan(y.y(107.9)));
    final area = _scene(d).tata.harga;
    for (final k in KondisiJenuh.values) {
      expect(tanda(k, 105), inInclusiveRange(area.atas, area.bawah));
    }
  });

  test('S/R sama dengan dan tanpa jenuh; scene-nya dianggap berbeda', () {
    final d = _data();
    const k = KonfigChart(sr: true);
    final tanpa = _scene(d, konfig: k);
    final dengan = _scene(d, konfig: k, jenuh: _jenuh(d, 60, 99, 108.5));
    List<(double, int)> angka(List<dynamic> l) => [
      for (final x in l) (x.harga as double, x.sentuhan as int),
    ];
    expect(angka(dengan.sr!.support), angka(tanpa.sr!.support));
    expect(angka(dengan.sr!.resist), angka(tanpa.sr!.resist));
    expect(dengan == tanpa, isFalse);
  });
}

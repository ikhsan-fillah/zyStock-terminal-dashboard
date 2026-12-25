import 'package:flutter_test/flutter_test.dart';
import 'package:zystock/core/chart/garis_jenuh.dart';
import 'package:zystock/core/pemindai/jenuh_bawah.dart';

DateTime _tgl(int i) => DateTime.utc(2026, 1, 1).add(Duration(days: i));

const _nilai = NilaiJenuh(
  tutup: 100,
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

/// Satu hari hasil; hanya kondisi, support, dan umur yang dipakai JB14.
HariJenuh _hari(int i, {KondisiJenuh? k, double? support, int? umur}) =>
    HariJenuh(
      tanggal: _tgl(i),
      tutup: 100,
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

/// Tanggal bar chart 0 sampai [n] - 1.
List<DateTime> _bar(int n) => [for (var i = 0; i < n; i++) _tgl(i)];

List<(int, int, double, bool)> _garis(JenuhChart j) => [
  for (final g in j.garis) (g.awal, g.akhir, g.support, g.berlaku),
];

List<(int, KondisiJenuh)> _tanda(JenuhChart j) => [
  for (final t in j.tanda) (t.indeks, t.kondisi),
];

void main() {
  const p = KondisiJenuh.pantau;
  const b = KondisiJenuh.berbalik;
  const x = KondisiJenuh.batal;

  test('garis hanya sepanjang hari kondisi berlaku; kondisi yang sudah lewat '
      'tidak berlaku', () {
    final j = JenuhChart.susun([
      _hari(2),
      _hari(3, k: p, support: 90, umur: 0),
      _hari(4, k: p, support: 90, umur: 1),
      _hari(5),
      _hari(6),
    ], _bar(7));
    expect(_garis(j), [(3, 4, 90, false)]);
    expect(_tanda(j), [(3, p)]);
    expect(j.kondisi, {3: p, 4: p});
  });

  test('Pantau yang diperbarui mengganti support: potongan baru, tanpa penanda '
      'baru', () {
    final j = JenuhChart.susun([
      _hari(0, k: p, support: 90, umur: 0),
      _hari(1, k: p, support: 85, umur: 0),
      _hari(2, k: p, support: 85, umur: 1),
    ], _bar(3));
    expect(_garis(j), [(0, 0, 90, false), (1, 2, 85, true)]);
    expect(_tanda(j), [(0, p)]);
  });

  test('Pantau, Berbalik, Batal: satu garis selama support sama, penanda tiap '
      'kondisi mulai', () {
    final j = JenuhChart.susun([
      _hari(0),
      _hari(1, k: p, support: 90, umur: 0),
      _hari(2, k: b, support: 90, umur: 0),
      _hari(3, k: b, support: 90, umur: 1),
      _hari(4, k: x, support: 90, umur: 0),
    ], _bar(5));
    expect(_garis(j), [(1, 4, 90, true)]);
    expect(_tanda(j), [(1, p), (2, b), (4, x)]);
  });

  test('dua kondisi terpisah dengan support sama tidak disambung', () {
    final j = JenuhChart.susun([
      _hari(0, k: p, support: 90, umur: 0),
      _hari(1),
      _hari(2, k: p, support: 90, umur: 0),
    ], _bar(3));
    expect(_garis(j), [(0, 0, 90, false), (2, 2, 90, true)]);
    expect(_tanda(j), [(0, p), (2, p)]);
  });

  test('hari pertama hasil yang kondisinya sudah berjalan tidak diberi '
      'penanda', () {
    final j = JenuhChart.susun([
      _hari(0, k: p, support: 90, umur: 3),
      _hari(1, k: p, support: 90, umur: 4),
    ], _bar(2));
    expect(j.tanda, isEmpty);
    expect(_garis(j), [(0, 1, 90, true)]);
  });

  test('hasil kosong, atau tanggalnya tidak ada di chart: tanpa apa pun', () {
    for (final j in [
      JenuhChart.susun(const [], _bar(5)),
      JenuhChart.susun([_hari(40, k: p, support: 90, umur: 0)], _bar(5)),
    ]) {
      expect(j.garis, isEmpty);
      expect(j.tanda, isEmpty);
      expect(j.kondisi, isEmpty);
    }
  });
}

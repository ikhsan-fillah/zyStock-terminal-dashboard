import 'package:flutter_test/flutter_test.dart';
import 'package:zystock/core/orbit/orbit_model.dart';
import 'package:zystock/data/repositories/orbit_repository_live.dart';

Map<String, dynamic> baris(
  String kode,
  int k, {
  Object? tutup = 5550,
  Object? alasan = '',
  Object? sinyal = 'netral',
}) => {
  'kode': kode,
  'hari_ke': k,
  'tanggal': '2026-11-${20 - k}',
  'tutup': tutup,
  'ubah_pct': -1.77,
  'ma20': 5254.25,
  'ma50': 5677.1,
  'vs_ma20_pct': 5.6,
  'vs_ma50_pct': -2.2,
  'stoch_k': 86.9,
  'stoch_d': 90.8,
  'vol_rasio': 0.61,
  'perhatian_alasan': alasan,
  'c20': 1,
  'm2050': -1,
  'kd': -1,
  'ms': 1,
  'm0': 1,
  'vc': 0,
  'cb': null,
  'cr': null,
  'skor': 1,
  'maks': 6,
  'sinyal': sinyal,
  'ada_broker': false,
};

void main() {
  test('kolom yang dibaca persis kolom nyata v_orbit_harian', () {
    expect(
      OrbitRepositoryLive.kolom.split(', '),
      containsAll([
        'kode',
        'hari_ke',
        'tanggal',
        'tutup',
        'ubah_pct',
        'ma20',
        'ma50',
        'vs_ma20_pct',
        'vs_ma50_pct',
        'stoch_k',
        'stoch_d',
        'vol_rasio',
        'perhatian_alasan',
        'c20',
        'm2050',
        'kd',
        'ms',
        'm0',
        'vc',
        'cb',
        'cr',
        'skor',
        'maks',
        'sinyal',
        'ada_broker',
      ]),
    );
    expect(OrbitRepositoryLive.kolom, isNot(contains('urutan_hari')));
  });

  test('menyusun jendela 11 hari per kode; IHSG jadi matahari', () {
    final d = OrbitRepositoryLive.susun(
      harian: [
        for (var k = 0; k < 11; k++) baris('BBCA', k),
        baris('IHSG', 0),
        baris('IHSG', 1),
        baris('ADRO', 0, alasan: 'stoch>95; big_akum'),
      ],
      sektor: [
        {'id': 'G', 'nama': 'Keuangan', 'urut': 7},
        {'id': 'A', 'nama': 'Energi', 'urut': 1},
      ],
      emiten: [
        {'kode': 'BBCA', 'sektor_id': 'G'},
        {'kode': 'ADRO', 'sektor_id': 'A'},
      ],
    );
    expect(d.saham.map((s) => s.kode), ['ADRO', 'BBCA']);
    expect(d.matahari!.kode, kodeIhsgOrbit);
    expect(d.matahari!.pada(2), isNull); // hari tanpa baris: null
    expect(d.matahari!.pada(1)!.tanggal, DateTime.utc(2026, 11, 19));
    final bbca = d.saham.last;
    expect(bbca.hari, hasLength(jumlahHariOrbit));
    expect(bbca.pada(10)!.tanggal, DateTime.utc(2026, 11, 10));
    expect(bbca.sektorId, 'G');
    expect(d.sektor.map((s) => s.id), ['A', 'G']); // urut
    expect(d.tanggalAcuan, DateTime.utc(2026, 11, 20));
    final adro = d.saham.first.pada(0)!;
    expect(adro.alasan.map((a) => a.teks), ['STOCH RSI >95', 'BIG ▲']);
    expect(adro.sinyal!.teks, '→ NETRAL +1/6');
  });

  test('baris tanpa data: tetap baris dengan angka null, tidak digambar', () {
    final d = OrbitRepositoryLive.susun(
      harian: [baris('BBCA', 0, tutup: null, sinyal: null)],
      sektor: const [],
      emiten: const [],
    );
    final h = d.saham.single.pada(0)!;
    expect(h.tutup, isNull);
    expect(h.bisaDigambar, isFalse);
    expect(h.sinyal!.terhitung, isFalse);
    expect(d.belumAdaDataPada(0), 1);
  });

  test('hari_ke di luar 0..10, kode kosong, atau saham tanpa sektor', () {
    final d = OrbitRepositoryLive.susun(
      harian: [
        baris('BBCA', 11),
        baris('BBCA', -1),
        baris('', 0),
        baris('GOTO', 0),
      ],
      sektor: const [],
      emiten: const [],
    );
    expect(d.saham.map((s) => s.kode), ['GOTO']);
    expect(d.saham.single.sektorId, isNull);
    expect(d.saham.single.kategori, isNull);
  });

  test('tanpa IHSG: matahari null; acuan dari saham', () {
    final d = OrbitRepositoryLive.susun(
      harian: [baris('BBCA', 0)],
      sektor: const [],
      emiten: const [],
    );
    expect(d.matahari, isNull);
    expect(d.tanggalAcuan, DateTime.utc(2026, 11, 20));
  });
}

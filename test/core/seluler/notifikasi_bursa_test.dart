// M1: mesin notifikasi jam bursa (MN4 sampai MN8, MN10, MN13, MN14).
import 'dart:convert';
import 'dart:io';
import 'dart:math';

import 'package:flutter_test/flutter_test.dart';
import 'package:zystock/core/buy_sell/tabel_peluang.dart' show SisiTitik;
import 'package:zystock/core/seluler/notifikasi_bursa.dart';
import 'package:zystock/core/status/freshness_status.dart';
import 'package:zystock/data/models/catatan_maju.dart';
import 'package:zystock/data/models/harga_siang.dart';

final _hari = DateTime.utc(2026, 12, 29);
final _kemarin = DateTime.utc(2026, 12, 28);

/// Instan untuk jam WIB "09.10" pada [_hari].
DateTime _pada(String jam) {
  final [j, m] = jam.split('.').map(int.parse).toList();
  return DateTime.utc(2026, 12, 29, j - 7, m);
}

List<dynamic> _baca(String p) => jsonDecode(File(p).readAsStringSync()) as List;

HargaSiang _h(
  String kode, {
  double harga = 100,
  double? tinggi,
  double? rendah,
  double dasar = 100,
  bool janggal = false,
  String jam = '10.00',
}) => HargaSiang(
  kode: kode,
  tanggal: _hari,
  waktuHarga: _pada(jam),
  buka: harga,
  tinggi: tinggi ?? harga,
  rendah: rendah ?? harga,
  harga: harga,
  volume: 1,
  janggal: janggal,
  diambil: _pada(jam),
  tutupKemarin: dasar,
);

TitikSiang _titik(String kode, {double harga = 100, SisiTitik? sisi}) =>
    TitikSiang(
      kode: kode,
      sisi: sisi ?? SisiTitik.buy,
      tanggal: _kemarin,
      hargaTitik: harga,
      tutup: harga,
      atr: 10,
    );

HasilPeriksaBursa _periksa(
  List<HargaSiang> harga, {
  List<TitikSiang> titik = const [],
  DaftarBursa daftar = const DaftarBursa(),
  String jam = '10.00',
  int batas = 3,
  FreshnessStatus status = FreshnessStatus.segar,
  bool gerak = true,
  bool tanda = true,
  bool gugur = false,
}) => periksaBursa(
  watchlist: [for (final h in harga) h.kode],
  harga: {for (final h in harga) h.kode: h},
  potret: const {},
  titik: titik,
  refDate: _kemarin,
  hariIni: _hari,
  sekarang: _pada(jam),
  status: status,
  batas: batas,
  kabarGerak: gerak,
  kabarTanda: tanda,
  kabarGugur: gugur,
  daftar: daftar,
);

void main() {
  test('satu hari sama dengan harapan_notifikasi.json', () {
    final harapan =
        jsonDecode(
              File('test/core/seluler/harapan_notifikasi.json')
                  .readAsStringSync(),
            )
            as Map<String, dynamic>;
    final kode = (harapan['kode'] as List).cast<String>();
    final dasar = {
      for (final b in _baca('assets/contoh/harga_siang.json'))
        (b as Map<String, dynamic>)['kode'] as String: HargaSiang.fromJson(b),
    };
    final semuaPotret = [
      for (final b in _baca('assets/contoh/harga_siang_potret.json'))
        PotretSiang.fromJson(b as Map<String, dynamic>),
    ];
    final titik = [
      for (final b in _baca('test/core/seluler/titik_siang_contoh.json'))
        TitikSiang.fromJson(b as Map<String, dynamic>),
    ];

    var daftar = const DaftarBursa();
    for (final l in (harapan['langkah'] as List).cast<Map<String, dynamic>>()) {
      final sampai = l['sampai'] as String;
      final batasWaktu = _pada(sampai);
      final potret = <String, List<PotretSiang>>{};
      for (final p in semuaPotret) {
        if (!p.waktuHarga.isAfter(batasWaktu)) (potret[p.kode] ??= []).add(p);
      }
      final harga = <String, HargaSiang>{
        for (final k in kode)
          if (potret[k] case final d?)
            k: HargaSiang(
              kode: k,
              tanggal: _hari,
              waktuHarga: d.last.waktuHarga,
              buka: d.first.harga,
              tinggi: d.map((p) => p.tinggi).reduce(max),
              rendah: d.map((p) => p.rendah).reduce(min),
              harga: d.last.harga,
              volume: d.last.volume,
              janggal: dasar[k]!.janggal,
              diambil: batasWaktu,
              tutupKemarin: dasar[k]!.tutupKemarin,
            ),
      };
      final h = periksaBursa(
        watchlist: kode,
        harga: harga,
        potret: potret,
        titik: titik,
        refDate: _kemarin,
        hariIni: _hari,
        sekarang: batasWaktu,
        status: FreshnessStatus.segar,
        batas: 3,
        kabarGerak: true,
        kabarTanda: true,
        kabarGugur: false,
        daftar: daftar,
      );
      daftar = h.daftar;
      final n = h.notifikasi;
      expect(n != null, l['kirim'], reason: sampai);
      expect(
        [for (final b in h.baru) (b.$1, b.$2 > 0 ? 'naik' : 'turun')],
        [for (final b in l['baru'] as List) ((b as List)[0], b[1])],
        reason: sampai,
      );
      if (n == null) continue;
      expect(n.judul, l['judul'], reason: sampai);
      expect(n.barisGerak, l['baris'], reason: sampai);
      expect(
        [for (final t in n.tanda) (t.kode, t.harga, t.titik)],
        [
          for (final t in l['tanda'] as List)
            (
              (t as Map)['kode'],
              (t['harga'] as num).toDouble(),
              (t['titik'] as num).toDouble(),
            ),
        ],
        reason: sampai,
      );
    }
  });

  test('susunan teks untuk kasus karangan', () {
    final harapan =
        jsonDecode(
              File('test/core/seluler/harapan_notifikasi.json')
                  .readAsStringSync(),
            )
            as Map<String, dynamic>;
    final kasus = (harapan['karangan'] as Map)['kasus'] as List;
    for (final k in kasus.cast<Map<String, dynamic>>()) {
      List<(String, double)> baca(String n) => [
        for (final x in k[n] as List)
          ((x as List)[0] as String, (x[1] as num).toDouble()),
      ];
      expect(
        barisGerakNotifikasi(
          batas: k['batas'] as int,
          naik: baca('naik'),
          turun: baca('turun'),
        ),
        k['baris'],
        reason: k['judul'] as String,
      );
    }
  });

  test('hari berganti, berbalik arah, dan naik lagi sesudah turun', () {
    final a = _periksa([_h('AAAA', harga: 104)]);
    expect(a.baru, [('AAAA', 1)]);
    final turun = _periksa([_h('AAAA', harga: 101)], daftar: a.daftar);
    expect(turun.notifikasi, isNull);
    final lagi = _periksa([_h('AAAA', harga: 105)], daftar: turun.daftar);
    expect(lagi.notifikasi, isNull);
    final balik = _periksa([_h('AAAA', harga: 96)], daftar: lagi.daftar);
    expect(balik.baru, [('AAAA', -1)]);
    final besok = _periksa(
      [_h('AAAA', harga: 104)],
      daftar: const DaftarBursa(
        tanggal: '2026-12-28',
        batas: 3,
        gerak: {'AAAA|1'},
      ),
    );
    expect(besok.baru, [('AAAA', 1)]);
  });

  test('MN13: batas diganti di tengah hari dicatat tanpa mengirim', () {
    final a = _periksa([_h('AAAA', harga: 104), _h('BBBB', harga: 102)]);
    final ganti = _periksa(
      [_h('AAAA', harga: 104), _h('BBBB', harga: 102)],
      batas: 2,
      daftar: a.daftar,
    );
    expect(ganti.notifikasi, isNull);
    expect(ganti.daftar.gerak, {'AAAA|1', 'BBBB|1'});
  });

  test('MN11: basi, kosong, dimatikan diam dan daftar tidak diubah', () {
    for (final s in [
      FreshnessStatus.basi,
      FreshnessStatus.kosong,
      FreshnessStatus.dimatikan,
    ]) {
      const daftar = DaftarBursa();
      final h = _periksa([_h('AAAA', harga: 110)], status: s);
      expect(h.notifikasi, isNull, reason: '$s');
      expect(h.daftar.tanggal, daftar.tanggal, reason: '$s');
    }
  });

  test('saham janggal dan titik di bawah Rp50 tidak dikabarkan', () {
    expect(
      _periksa([_h('AAAA', harga: 200, janggal: true)]).notifikasi,
      isNull,
    );
    expect(
      _periksa(
        [_h('AAAA', harga: 49, dasar: 49)],
        titik: [_titik('AAAA', harga: 40)],
      ).notifikasi,
      isNull,
    );
  });

  test('MN5: ambang jarak menurut jam', () {
    // Jarak = (harga - 100) / 10.
    bool kabar(double harga, String jam) =>
        _periksa(
          [_h('AAAA', harga: harga, dasar: harga)],
          titik: [_titik('AAAA')],
          jam: jam,
        ).notifikasi !=
        null;
    expect(kabar(103, '13.29'), isFalse);
    expect(kabar(105, '13.29'), isTrue);
    expect(kabar(103, '13.30'), isTrue);
    expect(kabar(101, '14.59'), isFalse);
    expect(kabar(101, '15.00'), isTrue);
  });

  test('MN10: gugur hanya untuk yang pernah dikabarkan, sekali', () {
    final gugur = [_h('AAAA', harga: 99, dasar: 99)];
    final titik = [_titik('AAAA')];
    expect(_periksa(gugur, titik: titik, gugur: true).notifikasi, isNull);
    final a = _periksa(
      [_h('AAAA', harga: 110, dasar: 110)],
      titik: titik,
      gugur: true,
    );
    expect(a.notifikasi!.judul, 'Tanda sementara, harga 10.00');
    final b = _periksa(gugur, titik: titik, gugur: true, daftar: a.daftar);
    expect(b.notifikasi!.judul, 'BUY sementara gugur, harga 10.00');
    expect(b.notifikasi!.baris, [
      '✕ BUY AAAA',
      'Titik 100 sudah ditembus. Tanda ini tidak kembali hari ini.',
    ]);
    expect(
      _periksa(gugur, titik: titik, gugur: true, daftar: b.daftar).notifikasi,
      isNull,
    );
  });

  test('daftar tersimpan yang rusak dianggap kosong', () {
    for (final isi in [null, 'x', 3, <String, dynamic>{'tanggal': 1}]) {
      expect(DaftarBursa.dariJson(isi).tanggal, '');
    }
    final d = DaftarBursa.dariJson(
      jsonDecode(
        jsonEncode(
          const DaftarBursa(
            tanggal: '2026-12-29',
            batas: 3,
            gerak: {'AAAA|1'},
          ).toJson(),
        ),
      ),
    );
    expect(d.gerak, {'AAAA|1'});
  });
}

// H2: Saham bergerak (LS9 sampai LS11).
import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:zystock/core/pemindai/saham_bergerak.dart';
import 'package:zystock/data/models/harga_siang.dart';

final _hari = DateTime.utc(2026, 12, 29);

HargaSiang _h(
  String kode, {
  double harga = 100,
  double? tinggi,
  double? rendah,
  double? dasar = 100,
  bool janggal = false,
}) => HargaSiang(
  kode: kode,
  tanggal: _hari,
  waktuHarga: DateTime.utc(2026, 12, 29, 6, 38),
  buka: harga,
  tinggi: tinggi ?? harga,
  rendah: rendah ?? harga,
  harga: harga,
  volume: 1,
  janggal: janggal,
  diambil: DateTime.utc(2026, 12, 29, 6, 38),
  tutupKemarin: dasar,
);

HasilGerak _gerak(List<HargaSiang> daftar, int batas) => sahamBergerak(
  kode: [for (final h in daftar) h.kode],
  harga: {for (final h in daftar) h.kode: h},
  hariIni: _hari,
  batas: batas,
);

void main() {
  test('sama dengan harapan_bergerak.json untuk 2, 3, 5, dan 10%', () {
    final harapan =
        jsonDecode(
              File('test/features/ihsg/harapan_bergerak.json')
                  .readAsStringSync(),
            )
            as Map<String, dynamic>;
    final harga = [
      for (final b
          in jsonDecode(
                File('assets/contoh/harga_siang.json').readAsStringSync(),
              )
              as List)
        HargaSiang.fromJson(b as Map<String, dynamic>),
    ];
    // Harapan dihitung atas Watchlist (39 saham), yang daftarnya tidak ikut di
    // data contoh. Watchlist di sini = saham yang disebut harapan; sisi, urutan,
    // dan batas tiap saham tetap diperiksa.
    final milik = {
      for (final v in harapan.values)
        for (final sisi in (v as Map).values)
          for (final daftar in (sisi as Map).values)
            for (final x in daftar as List) (x as List).first as String,
    };
    expect(milik.length, lessThanOrEqualTo(39));
    final watchlist = [
      for (final h in harga)
        if (milik.contains(h.kode)) h,
    ];
    for (final batas in pilihanBatasGerak) {
      final g = _gerak(watchlist, batas);
      for (final (nama, sisi) in [('naik', g.naik), ('turun', g.turun)]) {
        for (final (jenis, daftar) in [
          ('sekarang', sisi.sekarang),
          ('sempat', sisi.sempat),
        ]) {
          expect(
            [for (final x in daftar) x.kode],
            [
              for (final x in harapan['$batas'][nama][jenis] as List)
                (x as List).first,
            ],
            reason: '$batas% $nama $jenis',
          );
        }
      }
    }
  });

  test('tepat di batas ikut; satu saham bisa di kedua sisi', () {
    final g = _gerak([
      _h('PASS', harga: 103),
      _h('DUAA', harga: 96, tinggi: 104, rendah: 96),
    ], 3);
    expect([for (final x in g.naik.sekarang) x.kode], ['PASS']);
    expect([for (final x in g.naik.sempat) x.kode], ['DUAA']);
    expect([for (final x in g.turun.sekarang) x.kode], ['DUAA']);
  });

  test('janggal, tanpa tutup kemarin, dan IHSG tidak ikut', () {
    final g = _gerak([
      _h('JANG', harga: 120, janggal: true),
      _h('NULL', harga: 120, dasar: null),
      _h('^JKSE', harga: 120),
    ], 2);
    expect(g.naik.sekarang, isEmpty);
    expect(g.naik.sempat, isEmpty);
  });

  test('jam Lewat dari potret pertama yang melewati batas', () {
    PotretSiang p(int menit, double tinggi) => PotretSiang(
      kode: 'AAAA',
      waktuHarga: DateTime.utc(2026, 12, 29, 2, menit),
      tinggi: tinggi,
      rendah: 100,
      harga: tinggi,
      volume: 1,
    );
    String? lewat(List<PotretSiang> potret) => sahamBergerak(
      kode: const ['AAAA'],
      harga: {'AAAA': _h('AAAA', harga: 105)},
      hariIni: _hari,
      batas: 3,
      potret: {'AAAA': potret},
    ).naik.sekarang.single.lewat;
    expect(lewat([p(0, 101), p(5, 104), p(10, 106)]), '09.05');
    expect(lewat(const []), isNull);
  });
}

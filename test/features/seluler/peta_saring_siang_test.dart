// M4: Peta panas dan Saring siang (MP1 sampai MP5, MR1, MR2).
import 'package:flutter_test/flutter_test.dart';
import 'package:zystock/bersama/data_siang.dart';
import 'package:zystock/core/orbit/orbit_model.dart';
import 'package:zystock/core/pemindai/sinyal.dart';
import 'package:zystock/core/seluler/peta_panas.dart';
import 'package:zystock/core/seluler/saring.dart';
import 'package:zystock/data/models/harga_siang.dart';
import 'package:zystock/features/seluler/data_peta_panas.dart';
import 'package:zystock/features/seluler/panel_saring_daftar.dart';

final _hariIni = DateTime.utc(2027, 1, 5);
final _jam = DateTime.utc(2027, 1, 5, 6);

HargaSiang _harga(String kode, {double persen = 2, bool janggal = false}) =>
    HargaSiang(
      kode: kode,
      tanggal: _hariIni,
      waktuHarga: _jam,
      buka: 100,
      tinggi: 110,
      rendah: 90,
      harga: 100 + persen,
      volume: 10,
      tutupKemarin: 100,
      persen: persen,
      janggal: janggal,
      diambil: _jam,
    );

OrbitSaham _saham(String kode, int skor) => OrbitSaham(
  kode: kode,
  hari: [
    OrbitHari(
      tanggal: DateTime(2027, 1, 4),
      tutup: 500,
      ubahPct: -1,
      sinyal: SinyalSaham(skor: skor, maks: 6, label: LabelSinyal.naik),
    ),
  ],
);

void main() {
  test('MP2: batang + tanpa angka = jumlah saham', () {
    const kotak = [
      KotakPeta(kode: 'AAAA', persen: -6),
      KotakPeta(kode: 'BBBB', persen: 0),
      KotakPeta(kode: 'CCCC', persen: 4),
      KotakPeta(kode: 'DDDD', persen: null),
      KotakPeta(kode: 'EEEE', persen: null, janggal: true),
    ];
    final batang = hitungTingkat(kotak);
    expect(batang, hasLength(9));
    final dihitung = batang.fold(0, (a, b) => a + b);
    expect(dihitung + ringkasPeta(kotak).tanpaData, kotak.length);
  });

  test('MR1: malam memakai penutupan, siang hanya harga dan persen', () {
    final s = _saham('AAAA', 3);
    final malam = hargaSaring(s, null);
    expect((malam.harga, malam.persen), (500, -1));
    final siang = hargaSaring(
      s,
      DataSiang(sekarang: _jam, harga: {'AAAA': _harga('AAAA')}),
    );
    expect((siang.harga, siang.persen), (102, 2));
    expect(s.pada(0)!.sinyal!.skor, 3);
  });

  test('MU6: janggal tanpa harga dan persen', () {
    final h = hargaSaring(
      _saham('AAAA', 3),
      DataSiang(
        sekarang: _jam,
        harga: {'AAAA': _harga('AAAA', janggal: true)},
      ),
    );
    expect((h.harga, h.persen, h.janggal), (null, null, true));
  });

  test('MR2: Label terkuat menurut arah saringan; Naik, Turun, Kode', () {
    final daftar = [_saham('BBBB', 2), _saham('AAAA', 5), _saham('CCCC', -4)];
    const harga = <String, HargaSaring>{
      'AAAA': (harga: 1, persen: -1, jam: null, janggal: false),
      'BBBB': (harga: 1, persen: 3, jam: null, janggal: false),
      'CCCC': (harga: null, persen: null, jam: null, janggal: false),
    };
    List<String> urut(UrutSaring u, PilihanSaring p) => [
      for (final s in urutSaring(daftar, u, p, harga)) s.kode,
    ];
    expect(urut(UrutSaring.terkuat, PilihanSaring.sinyalNaik), [
      'AAAA',
      'BBBB',
      'CCCC',
    ]);
    expect(urut(UrutSaring.terkuat, PilihanSaring.sinyalTurun).first, 'CCCC');
    expect(urut(UrutSaring.naik, PilihanSaring.sinyalNaik), [
      'BBBB',
      'AAAA',
      'CCCC',
    ]);
    expect(urut(UrutSaring.kode, PilihanSaring.sinyalNaik), [
      'AAAA',
      'BBBB',
      'CCCC',
    ]);
  });
}

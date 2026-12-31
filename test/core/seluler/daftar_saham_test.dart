// M1: urutan dan pencarian Daftar saham (MD4, MD5).
import 'package:flutter_test/flutter_test.dart';
import 'package:zystock/core/seluler/daftar_saham.dart';

const _butir = <ButirUrut>[
  (kode: 'DDDD', persen: null),
  (kode: 'BBBB', persen: -5),
  (kode: 'CCCC', persen: 2),
  (kode: 'AAAA', persen: 2),
  (kode: 'EEEE', persen: 4),
  (kode: 'FFFF', persen: null),
];

void main() {
  test('empat urutan; "-" selalu paling bawah, sama menurut kode', () {
    expect(urutDaftar(_butir, UrutDaftar.bergerak), [
      'BBBB', 'EEEE', 'AAAA', 'CCCC', 'DDDD', 'FFFF', //
    ]);
    expect(urutDaftar(_butir, UrutDaftar.naik), [
      'EEEE', 'AAAA', 'CCCC', 'BBBB', 'DDDD', 'FFFF', //
    ]);
    expect(urutDaftar(_butir, UrutDaftar.turun), [
      'BBBB', 'AAAA', 'CCCC', 'EEEE', 'DDDD', 'FFFF', //
    ]);
    expect(urutDaftar(_butir, UrutDaftar.kode), [
      'AAAA', 'BBBB', 'CCCC', 'DDDD', 'EEEE', 'FFFF', //
    ]);
  });

  test('cari mencocokkan awal kode', () {
    const kode = ['BBCA', 'BBRI', 'ABBA'];
    expect(cocokkanKode(kode, ' bb'), ['BBCA', 'BBRI']);
    expect(cocokkanKode(kode, ''), kode);
    expect(cocokkanKode(kode, 'ZZZZ'), isEmpty);
  });
}

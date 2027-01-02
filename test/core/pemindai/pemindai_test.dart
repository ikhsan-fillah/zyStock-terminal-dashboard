import 'package:flutter_test/flutter_test.dart';
import 'package:zystock/core/broker/kategori_broker.dart';
import 'package:zystock/core/pemindai/pemindai.dart';

KategoriBroker _kat(String big, String ritel) => KategoriBroker(
  big: KategoriKelompok.dariString(big),
  ritel: KategoriKelompok.dariString(ritel),
);

final _data = [
  const BarisPemindai(kode: 'AAAA', tutup: 100, ubahPct: 1.5, stochK: 50),
  BarisPemindai(
    kode: 'BBBB',
    tutup: 200,
    ubahPct: -4.5,
    stochK: 97,
    adaB: true,
    kategori: _kat('AAA', 'DDD'),
  ),
  const BarisPemindai(kode: 'CCCC', tutup: 50),
  BarisPemindai(
    kode: 'DDDD',
    tutup: 10,
    ubahPct: 1.5,
    adaB: true,
    kategori: _kat('DDD', 'AAA'),
  ),
  // Kategori ada tetapi tanpa B: tidak boleh tampil atau dihitung.
  BarisPemindai(kode: 'EEEE', tutup: 5, ubahPct: 0, kategori: _kat('AAA', 'AAA')),
];

List<String> _kode(List<BarisPemindai> l) => [for (final b in l) b.kode];

void main() {
  group('urutan', () {
    test('bawaan: Ubah menurun, null di akhir, seri menurut kode', () {
      expect(
        _kode(saringDanUrut(_data)),
        ['AAAA', 'DDDD', 'EEEE', 'BBBB', 'CCCC'],
      );
    });
    test('Kode menaik; klik lagi membalik', () {
      var u = UrutanPemindai.bawaan.klik(KolomPemindai.kode);
      expect(u.naik, isTrue);
      expect(
        _kode(saringDanUrut(_data, urutan: u)),
        ['AAAA', 'BBBB', 'CCCC', 'DDDD', 'EEEE'],
      );
      u = u.klik(KolomPemindai.kode);
      expect(u.naik, isFalse);
      expect(_kode(saringDanUrut(_data, urutan: u)).first, 'EEEE');
    });
    test('kolom angka mulai menurun; null tetap di akhir saat menaik', () {
      var u = UrutanPemindai.bawaan.klik(KolomPemindai.tutup);
      expect(u.naik, isFalse);
      u = u.klik(KolomPemindai.ubah);
      expect(u.naik, isFalse);
      u = u.klik(KolomPemindai.ubah);
      expect(u.naik, isTrue);
      expect(_kode(saringDanUrut(_data, urutan: u)).last, 'CCCC');
    });
    test('stabil: dua kali hasilnya sama', () {
      expect(_kode(saringDanUrut(_data)), _kode(saringDanUrut(_data)));
    });
  });

  group('filter dan cari', () {
    test('B', () {
      expect(
        _kode(saringDanUrut(_data, filter: FilterPemindai.b)),
        ['DDDD', 'BBBB'],
      );
    });
    test('Perhatian: Stoch di luar 5 sampai 95 dan ubah mutlak 4% atau lebih', () {
      expect(
        _kode(saringDanUrut(_data, filter: FilterPemindai.perhatian)),
        contains('BBBB'),
      );
      expect(const BarisPemindai(kode: 'X', ubahPct: 3.99).perhatian, isFalse);
      expect(const BarisPemindai(kode: 'X', ubahPct: 4).perhatian, isTrue);
    });
    test('Big dan Ritel akum/dist hanya saham ber-B', () {
      expect(
        _kode(saringDanUrut(_data, filter: FilterPemindai.bigAkum)),
        ['BBBB'],
      );
      expect(
        _kode(saringDanUrut(_data, filter: FilterPemindai.bigDist)),
        ['DDDD'],
      );
      expect(
        _kode(saringDanUrut(_data, filter: FilterPemindai.ritelAkum)),
        ['DDDD'],
      );
      expect(
        _kode(saringDanUrut(_data, filter: FilterPemindai.ritelDist)),
        ['BBBB'],
      );
    });
    test('kategori tanpa B tidak tampil dan tidak masuk Perhatian', () {
      final e = _data.last;
      expect(e.kategoriTampil, isNull);
      expect(e.perhatian, isFalse);
    });
    test('cari: potongan kode tanpa beda huruf; kombinasi dengan filter', () {
      expect(_kode(saringDanUrut(_data, cari: 'bb')), ['BBBB']);
      expect(
        _kode(saringDanUrut(_data, cari: 'd', filter: FilterPemindai.b)),
        ['DDDD'],
      );
      expect(saringDanUrut(_data, cari: 'zz'), isEmpty);
    });
  });

  group('Peta panas', () {
    test('urut ubah menurun dan filter Naik/Turun/B', () {
      expect(_kode(ubinPeta(_data)).first, 'AAAA');
      expect(_kode(ubinPeta(_data, filter: FilterPeta.naik)), ['AAAA', 'DDDD']);
      expect(_kode(ubinPeta(_data, filter: FilterPeta.turun)), ['BBBB']);
      expect(_kode(ubinPeta(_data, filter: FilterPeta.b)), ['DDDD', 'BBBB']);
    });
    test('ubah -0,004 bukan turun (arah mengikuti angka tampil)', () {
      const k = [BarisPemindai(kode: 'ZZZZ', ubahPct: -0.004)];
      expect(ubinPeta(k, filter: FilterPeta.turun), isEmpty);
      expect(ubinPeta(k, filter: FilterPeta.naik), isEmpty);
    });
    test('n dari N', () {
      expect(teksNdariN(2, 5), '2 dari 5');
    });
  });
}

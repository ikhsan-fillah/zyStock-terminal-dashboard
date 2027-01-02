import 'package:flutter_test/flutter_test.dart';
import 'package:zystock/core/orbit/orbit_model.dart';
import 'package:zystock/core/seluler/peta_panas.dart';

KotakPeta _k(String kode, double? p, {bool saya = false, bool b = false}) =>
    KotakPeta(kode: kode, persen: p, watchlistSaya: saya, adaB: b);

final _contoh = [
  _k('AAAA', 3.2, saya: true, b: true),
  _k('BBBB', -2),
  _k('CCCC', 0),
  _k('DDDD', null),
  _k('EEEE', 7.5),
  _k('FFFF', -0.004),
  _k('GGGG', -6, saya: true),
];

void main() {
  test('ringkasPeta: tanpa data tidak dihitung naik, datar, atau turun', () {
    final r = ringkasPeta(_contoh);
    expect(r.naik, 2);
    expect(r.turun, 2);
    // CCCC (0) dan FFFF (membulat ke 0,00) adalah datar sungguhan.
    expect(r.datar, 2);
    expect(r.tanpaData, 1);
  });

  test('naikTerbesar dan turunTerbesar: urut, hanya yang searah, terbatas', () {
    expect(naikTerbesar(_contoh).map((k) => k.kode), ['EEEE', 'AAAA']);
    expect(turunTerbesar(_contoh).map((k) => k.kode), ['GGGG', 'BBBB']);
    final banyak = [for (var i = 0; i < 20; i++) _k('A$i', i + 1)];
    expect(naikTerbesar(banyak), hasLength(jumlahKotakTerbesar));
    expect(naikTerbesar(banyak, 3).first.kode, 'A19');
  });

  group('saringPeta', () {
    test('Semua + naik ke turun: tanpa data di ujung', () {
      final h = saringPeta(_contoh);
      expect(h.first.kode, 'EEEE');
      expect(h.last.kode, 'DDDD');
    });

    test('Turun ke naik: tanpa data tetap di ujung', () {
      final h = saringPeta(_contoh, urut: UrutPeta.turunKeNaik);
      expect(h.first.kode, 'GGGG');
      expect(h.last.kode, 'DDDD');
    });

    test('urut kode', () {
      final h = saringPeta(_contoh, urut: UrutPeta.kode);
      expect(h.map((k) => k.kode).toList(), [
        'AAAA',
        'BBBB',
        'CCCC',
        'DDDD',
        'EEEE',
        'FFFF',
        'GGGG',
      ]);
    });

    test('Watchlist saya dan Saham B', () {
      expect(
        saringPeta(_contoh, filter: FilterPeta.watchlist).map((k) => k.kode),
        containsAll(['AAAA', 'GGGG']),
      );
      expect(
        saringPeta(_contoh, filter: FilterPeta.sahamB).map((k) => k.kode),
        ['AAAA'],
      );
    });

    test('cari memakai awalan kode, tanpa beda huruf', () {
      expect(saringPeta(_contoh, cari: ' bb ').map((k) => k.kode), ['BBBB']);
      expect(saringPeta(_contoh, cari: 'ZZ'), isEmpty);
    });

    test('Sektor belum menyaring apa pun', () {
      expect(saringPeta(_contoh, filter: FilterPeta.sektor), hasLength(7));
      expect(FilterPeta.sektor.aktif, isFalse);
    });
  });

  test('susunKotak: ubahPct hari ke-0 dan penanda Watchlist saya', () {
    OrbitSaham s(String kode, double? ubah, {bool b = false}) => OrbitSaham(
      kode: kode,
      adaB: b,
      hari: [
        OrbitHari(ubahPct: ubah),
        ...List<OrbitHari?>.filled(jumlahHariOrbit - 1, null),
      ],
    );
    final d = OrbitSnapshot(
      matahari: null,
      sektor: const [],
      saham: [
        s('AAAA', 1.5, b: true),
        s('BBBB', null),
        OrbitSaham(
          kode: 'CCCC',
          hari: List<OrbitHari?>.filled(jumlahHariOrbit, null),
        ),
      ],
    );
    final k = susunKotak(d, {'AAAA'});
    expect(k[0].persen, 1.5);
    expect(k[0].watchlistSaya, isTrue);
    expect(k[0].adaB, isTrue);
    expect(k[1].persen, isNull);
    // Tanpa baris hari terbaru: tidak ada data, bukan nol.
    expect(k[2].persen, isNull);
    expect(k[2].datar, isFalse);
  });
}

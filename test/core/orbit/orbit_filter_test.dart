import 'package:flutter_test/flutter_test.dart';
import 'package:zystock/core/broker/perhatian.dart';
import 'package:zystock/core/orbit/orbit_filter.dart';
import 'package:zystock/core/orbit/orbit_model.dart';
import 'package:zystock/core/pemindai/sinyal.dart';

OrbitHari hari({
  double? ubah = 1,
  double? vs20 = 2,
  double? vs50 = 1,
  double? vol = 1,
  String alasan = '',
  LabelSinyal? label,
}) => OrbitHari(
  tanggal: DateTime.utc(2026, 11, 20),
  tutup: vs20 == null ? null : 1000,
  ubahPct: ubah,
  vsMa20Pct: vs20,
  vsMa50Pct: vs50,
  volRasio: vol,
  alasan: alasanDariServer(alasan, ubahPct: ubah),
  sinyal: label == null ? null : SinyalSaham(label: label, skor: 3, maks: 6),
);

OrbitSaham saham(
  String kode,
  OrbitHari? h0, {
  bool b = false,
  String? sektor = 'G',
}) => OrbitSaham(
  kode: kode,
  adaB: b,
  sektorId: sektor,
  hari: [h0, ...List<OrbitHari?>.filled(jumlahHariOrbit - 1, null)],
);

const _sek = [
  OrbitSektor(id: 'G', nama: 'Keuangan', urut: 7),
  OrbitSektor(id: 'A', nama: 'Energi', urut: 1),
];

void main() {
  final data = OrbitSnapshot(
    matahari: null,
    sektor: _sek,
    saham: [
      saham(
        'BBCA',
        hari(ubah: 2, alasan: 'big_akum', label: LabelSinyal.naik),
        b: true,
      ),
      saham(
        'BBRI',
        hari(
          ubah: -5,
          vol: 2.5,
          alasan: 'ubah>=4%; big_dist',
          label: LabelSinyal.turun,
        ),
        b: true,
      ),
      saham('ADRO', hari(ubah: 0, vs20: -3, vs50: -1), sektor: 'A'),
      saham('TLKM', hari(ubah: null, alasan: 'stoch>95'), sektor: null),
      saham('GOTO', null),
      saham('XXXX', hari(vs20: null)),
    ],
  );

  test('hanya saham dengan data yang digambar; sisanya terhitung', () {
    expect(data.terisiPada(0).map((s) => s.kode), [
      'BBCA',
      'BBRI',
      'ADRO',
      'TLKM',
    ]);
    expect(data.belumAdaDataPada(0), 2);
    expect(data.belumAdaDataPada(5), 6);
  });

  test('filter: semua, B, akum, dist, perhatian, sinyal', () {
    List<String> kode(FilterOrbit f) => [
      for (final s in sahamAktif(data, k: 0, filter: f)) s.kode,
    ];
    expect(kode(FilterOrbit.semua), ['BBCA', 'BBRI', 'ADRO', 'TLKM']);
    expect(kode(FilterOrbit.b), ['BBCA', 'BBRI']);
    expect(kode(FilterOrbit.akum), ['BBCA']);
    expect(kode(FilterOrbit.dist), ['BBRI']);
    expect(kode(FilterOrbit.perhatian), ['BBCA', 'BBRI', 'TLKM']);
    expect(kode(FilterOrbit.sinyalNaik), ['BBCA']);
    expect(kode(FilterOrbit.sinyalTurun), ['BBRI']);
  });

  test('angka di chip dihitung dari saham yang punya data', () {
    final n = hitungFilter(data, 0);
    expect(n[FilterOrbit.semua], 4);
    expect(n[FilterOrbit.perhatian], 3);
    expect(n[FilterOrbit.b], 2);
  });

  test('sektor, pencarian, dan filter berlaku bersama (AND)', () {
    expect(
      sahamAktif(
        data,
        k: 0,
        filter: FilterOrbit.semua,
        sektorId: 'A',
      ).map((s) => s.kode),
      ['ADRO'],
    );
    expect(
      sahamAktif(
        data,
        k: 0,
        filter: FilterOrbit.b,
        q: 'BBR',
      ).map((s) => s.kode),
      ['BBRI'],
    );
    expect(
      sahamAktif(data, k: 0, filter: FilterOrbit.b, sektorId: 'A'),
      isEmpty,
    );
  });

  test('saham tanpa sektor masuk "Lainnya", tidak dihilangkan', () {
    final tata = sektorTata(data);
    expect(tata.map((s) => s.id), ['A', 'G', idSektorLainnya]);
    expect(
      sahamAktif(
        data,
        k: 0,
        filter: FilterOrbit.semua,
        sektorId: idSektorLainnya,
      ).map((s) => s.kode),
      ['TLKM'],
    );
    // Tanpa saham tanpa sektor, "Lainnya" tidak muncul.
    final bersih = OrbitSnapshot(
      matahari: null,
      sektor: _sek,
      saham: [saham('BBCA', hari())],
    );
    expect(sektorTata(bersih).map((s) => s.id), ['A', 'G']);
  });

  test('normalisasi cari: kapital, huruf saja, maks 6', () {
    expect(normalKodeCari('bb1c a'), 'BBCA');
    expect(normalKodeCari('abcdefgh'), 'ABCDEF');
    expect(sahamPersis(data, 'BBCA')?.kode, 'BBCA');
    expect(sahamPersis(data, 'BBC'), isNull);
    expect(sahamPersis(data, ''), isNull);
  });

  test('urut |ubah| menurun; ubah null di akhir', () {
    final u = urutUbah(data.terisiPada(0), 0);
    expect(u.map((s) => s.kode), ['BBRI', 'BBCA', 'ADRO', 'TLKM']);
  });

  test('ringkasan sektor: rata-rata hanya dari ubah yang ada; kosong "-"', () {
    final r = ringkasSektor(data, 0);
    final g = r.firstWhere((x) => x.sektor.id == 'G');
    expect(g.jumlah, 2);
    expect(g.rataUbahPct, closeTo(-1.5, 1e-12));
    final a = r.firstWhere((x) => x.sektor.id == 'A');
    expect(a.rataUbahPct, 0); // nol sungguhan
    final l = r.firstWhere((x) => x.sektor.id == idSektorLainnya);
    expect(l.jumlah, 1);
    expect(l.rataUbahPct, isNull);
  });

  test('kondisi pasar: tanpa ubah bukan "tetap"; nol sungguhan tetap', () {
    final k = kondisiOrbit(data, 0);
    expect(k.total, 4);
    expect((k.naik, k.tetap, k.turun), (1, 1, 1));
    expect(k.adaUbah, 3);
    expect(k.diAtasMa20, 3);
    expect(k.diAtasMa50, 3);
    expect(k.volumeTinggi, 1);
    expect(k.perhatian, 3);
    expect(kondisiOrbit(data, 7).total, 0);
  });
}

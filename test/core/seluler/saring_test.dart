import 'package:flutter_test/flutter_test.dart';
import 'package:zystock/core/broker/kategori_broker.dart';
import 'package:zystock/core/broker/perhatian.dart';
import 'package:zystock/core/orbit/orbit_filter.dart';
import 'package:zystock/core/orbit/orbit_model.dart';
import 'package:zystock/core/pemindai/sinyal.dart';
import 'package:zystock/core/seluler/saring.dart';
import 'package:zystock/data/repositories/orbit_repository_contoh.dart';

OrbitSaham _saham(String kode, OrbitHari hari) => OrbitSaham(
  kode: kode,
  hari: [hari, ...List<OrbitHari?>.filled(jumlahHariOrbit - 1, null)],
);

OrbitHari _sinyal({required int skor, required double ubah}) => OrbitHari(
  tutup: 100,
  vsMa20Pct: 1,
  ubahPct: ubah,
  sinyal: SinyalSaham(
    label: LabelSinyal.naik,
    skor: skor,
    maks: 6,
    c20: 1,
    m2050: 1,
    kd: 1,
    ms: 1,
    m0: skor >= 5 ? 1 : 0,
    vc: skor >= 6 ? 1 : 0,
  ),
);

void main() {
  test(
    'angka chip dan daftar sama dengan fungsi Orbit (data contoh)',
    () async {
      final d = await const OrbitRepositoryContoh().baca();
      final orbit = hitungFilter(d, 0);
      final hp = hitungSaring(d);
      for (final p in PilihanSaring.values) {
        expect(hp[p], orbit[p.filter], reason: p.label);
        expect(daftarSaring(d, p).length, orbit[p.filter], reason: p.label);
        expect(
          daftarSaring(d, p).map((s) => s.kode).toSet(),
          sahamAktif(d, k: 0, filter: p.filter).map((s) => s.kode).toSet(),
          reason: p.label,
        );
      }
      // Data contoh harus memberi sesuatu untuk dibandingkan.
      expect(orbit.values.fold<int>(0, (a, b) => a + b), greaterThan(0));
    },
  );

  test('sinyal: skor terkuat dulu, seri menurut besar perubahan', () {
    final d = OrbitSnapshot(
      matahari: null,
      sektor: const [],
      saham: [
        _saham('AAAA', _sinyal(skor: 4, ubah: 9)),
        _saham('BBBB', _sinyal(skor: 6, ubah: 1)),
        _saham('CCCC', _sinyal(skor: 4, ubah: 10)),
      ],
    );
    expect(
      [for (final s in daftarSaring(d, PilihanSaring.sinyalNaik)) s.kode],
      ['BBBB', 'CCCC', 'AAAA'],
    );
  });

  test('keterangan sinyal: jumlah komponen dan harga yang berlawanan', () {
    expect(
      keteranganSaring(PilihanSaring.sinyalNaik, _sinyal(skor: 6, ubah: 1)),
      '6 dari 6 komponen naik',
    );
    expect(
      keteranganSaring(PilihanSaring.sinyalNaik, _sinyal(skor: 4, ubah: -1)),
      '4 dari 6 komponen naik, harga turun',
    );
    expect(keteranganSaring(PilihanSaring.sinyalNaik, const OrbitHari()), '-');
  });

  test('alasan Perhatian memakai kata, tanpa ▲ ▼ (aturan f Android)', () {
    final h = OrbitHari(
      ubahPct: -5,
      alasan: alasanDariServer(
        'big_akum; ritel_dist; stoch>95; ubah>=4%',
        ubahPct: -5,
      ),
    );
    final teks = keteranganSaring(PilihanSaring.perhatian, h);
    expect(
      teks,
      'BIG akumulasi · RITEL distribusi · Stoch RSI >95 · '
      'turun 4% atau lebih',
    );
    expect(teks, isNot(contains('▲')));
    expect(teks, isNot(contains('▼')));
  });

  test('kelompok: konsisten 7D = 1M; belum lengkap tidak dibaca', () {
    KelompokSaring k(String huruf, {bool cukup = true}) =>
        kelompokSaring(KategoriKelompok.dariString(huruf), cukup: cukup);
    expect(k('AA '), KelompokSaring.akumulasi);
    expect(k('DDA'), KelompokSaring.distribusi);
    expect(k('AD '), KelompokSaring.campur);
    expect(k('  A'), KelompokSaring.belumAda);
    expect(k('AA ', cukup: false), KelompokSaring.belumAda);
    expect(kelompokSaring(null, cukup: true), KelompokSaring.belumAda);
  });
}

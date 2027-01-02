import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:zystock/core/buy_sell/calon.dart';
import 'package:zystock/core/buy_sell/tabel_peluang.dart';
import 'package:zystock/core/status/freshness_status.dart';
import 'package:zystock/data/models/catatan_maju.dart';
import 'package:zystock/data/models/harga_siang.dart';
import 'package:zystock/data/repositories/catatan_maju_repository_contoh.dart';

const _paket = 'docs/2026-12-29';

List<Map<String, dynamic>> _json(String f) => [
  for (final b in jsonDecode(File('$_paket/$f').readAsStringSync()) as List)
    b as Map<String, dynamic>,
];

CatatanMajuRepositoryContoh _repo() => CatatanMajuRepositoryContoh(
  (aset) async => File(aset).readAsStringSync(),
);

const SaringanCatatan _semua = (
  lingkup: LingkupDaftar.semua,
  jenis: null,
  sisi: null,
  status: StatusSaring.semua,
);

void main() {
  test('CM1: semua contoh terbaca, null tetap null dan 0 tetap 0', () async {
    final repo = _repo();
    final calon = await repo.calon();
    expect(calon, isNotEmpty);
    expect(calon.every((c) => c.harian.isNotEmpty), isTrue);
    expect(calon.where((c) => c.persen == null), isNotEmpty);
    expect(await repo.titik(), isNotEmpty);
    expect((await repo.malam())!.versi, 'bs-1');
    expect(await repo.ringkas(), hasLength(4));
    expect(await repo.ketepatan(), hasLength(8));
    final ringkas = (await repo.ringkas()).firstWhere((r) => r.selesai < 30);
    expect(ringkas.target, isNull);
    final catatan = await repo.catatan(_semua);
    expect(catatan, hasLength(30));
    expect(catatan.any((c) => c.hari == 0), isTrue);
  });

  test('CM26: halaman kedua tanpa baris dobel, saringan cocok', () async {
    final repo = _repo();
    final a = await repo.catatan(_semua);
    final b = await repo.catatan(_semua, dari: 30);
    expect({for (final c in [...a, ...b]) c.id}, hasLength(60));
    final sell = await repo.catatan((
      lingkup: LingkupDaftar.watchlist,
      jenis: JenisCatatan.terkuat,
      sisi: SisiTitik.sell,
      status: StatusSaring.selesai,
    ));
    expect(
      sell.every(
        (c) =>
            c.jenis == JenisCatatan.terkuat &&
            c.sisi == SisiTitik.sell &&
            c.status == StatusCatatan.selesai,
      ),
      isTrue,
    );
    final n = await repo.hitung(_semua);
    expect(n.total, greaterThan(n.selesai));
  });

  test('CM1: enum tidak dikenal menjadi null, faktor 0,2 terbaca', () {
    final baris = _json('catatan-maju/contoh/kasus_khusus.json');
    expect(baris.map(CatatanMaju.fromJson).map((c) => c.faktorHarga),
        contains(0.2));
    final c = CatatanMaju.fromJson({
      ...baris.first,
      'status': 'entah',
      'hasil': 'entah',
      'status_titik': null,
    });
    expect((c.status, c.hasil, c.statusTitik), (null, null, null));
  });

  test('CM33: penggabungan sama dengan contoh/siang/harapan.json', () {
    final harapan =
        jsonDecode(
              File(
                '$_paket/catatan-maju/contoh/siang/harapan.json',
              ).readAsStringSync(),
            )
            as Map<String, dynamic>;
    final titik = _json(
      'catatan-maju/contoh/siang/titik_siang.json',
    ).map(TitikSiang.fromJson).toList();
    final harga = {
      for (final h in _json(
        'buy-sell/contoh/harga_siang.json',
      ).map(HargaSiang.fromJson))
        h.kode: h,
    };
    final potret = <String, List<PotretSiang>>{};
    for (final p in _json(
      'buy-sell/contoh/harga_siang_potret.json',
    ).map(PotretSiang.fromJson)) {
      potret.putIfAbsent(p.kode, () => []).add(p);
    }
    final ref = DateTime.utc(2026, 12, 28);
    final hariIni = DateTime.utc(2026, 12, 29);
    final sementara = barisSementara(
      titik: titik,
      refDate: ref,
      harga: harga,
      potret: potret,
      hariIni: hariIni,
      status: FreshnessStatus.segar,
    )!;
    String kunci(String k, String s) => '$k $s';
    final dapat = {
      for (final b in sementara)
        kunci(b.titik.kode, b.titik.sisi.name.toUpperCase()): (
          b.gugur,
          b.jamGugur,
        ),
    };
    final mau = {
      for (final m in harapan['sementara'] as List)
        kunci(m['kode'] as String, m['sisi'] as String): (
          m['gugur'] as bool,
          m['jam_gugur'] as String?,
        ),
    };
    expect(dapat, mau);
    for (final m in harapan['sementara'] as List) {
      final b = sementara.firstWhere(
        (b) =>
            b.titik.kode == m['kode'] &&
            b.titik.sisi.name.toUpperCase() == m['sisi'],
      );
      expect(b.jarak!, closeTo((m['jarak_gerak_wajar'] as num), 1e-4));
    }

    final gugur = <String, String?>{};
    for (final c in _json(
      'catatan-maju/contoh/siang/calon_harian.json',
    ).map(CalonHarian.fromJson)) {
      final h = harga[c.kode];
      if (h == null) continue;
      final k = keadaanTitik(
        c.sisi,
        c.hargaTitik,
        h,
        potret[c.kode] ?? const [],
      );
      if (k.gugur) gugur[kunci(c.kode, c.sisi.name.toUpperCase())] = k.jam;
    }
    expect(gugur, {
      for (final m in harapan['calon_gugur'] as List)
        kunci(m['kode'] as String, m['sisi'] as String):
            m['jam_gugur'] as String?,
    });

    // CM32. Tanggal titik bukan penutupan terakhir: tidak dipakai.
    expect(
      barisSementara(
        titik: titik,
        refDate: hariIni,
        harga: harga,
        potret: potret,
        hariIni: hariIni,
        status: FreshnessStatus.segar,
      ),
      isNull,
    );
  });

  test('CM4: lima status dan pesan sebagian per saringan', () async {
    final malam = (await _repo().malam())!;
    expect(statusCalon(null, null), FreshnessStatus.kosong);
    expect(statusCalon(malam, malam.tanggal), FreshnessStatus.segar);
    expect(
      statusCalon(malam, malam.tanggal.add(const Duration(days: 1))),
      FreshnessStatus.basi,
    );
    final kurang = MalamCatatan(
      tanggal: malam.tanggal,
      versi: 'bs-1',
      dihitungPada: null,
      terlambat: false,
      sahamAktif: 2,
      belumMasuk: const ['AAAA', 'BBBB'],
      gagal: const [],
    );
    expect(statusCalon(kurang, malam.tanggal), FreshnessStatus.sebagian);
    expect(pesanSebagian(kurang, null).single, startsWith('Harga 2 saham'));
    expect(pesanSebagian(kurang, {'AAAA'}).single, startsWith('Harga 1 saham'));
    expect(pesanSebagian(kurang, {'CCCC'}), isEmpty);
  });

  test('CM1: hanya membaca', () {
    final isi = File(
      'lib/data/repositories/catatan_maju_repository_live.dart',
    ).readAsStringSync();
    expect(RegExp(r'\.(insert|update|delete|upsert|rpc)\(').hasMatch(isi), isFalse);
  });
}

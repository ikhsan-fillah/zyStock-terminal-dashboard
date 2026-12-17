import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart' show Override;
import 'package:flutter_test/flutter_test.dart';
import 'package:zystock/core/broker/kategori_broker.dart';
import 'package:zystock/core/orbit/orbit_filter.dart';
import 'package:zystock/core/orbit/orbit_math.dart';
import 'package:zystock/core/orbit/orbit_model.dart';
import 'package:zystock/core/status/freshness_status.dart';
import 'package:zystock/core/watchlist/universe.dart';
import 'package:zystock/data/repositories/orbit_repository.dart';
import 'package:zystock/data/repositories/providers.dart';
import 'package:zystock/features/detail/broker/data_broker.dart';
import 'package:zystock/features/orbit/orbit_gerak.dart';
import 'package:zystock/features/orbit/orbit_state.dart';
import 'package:zystock/features/watchlist/data_universe.dart';

OrbitHari _hari(DateTime t, {double? vs20 = 3, double? ubah = 1}) => OrbitHari(
  tanggal: t,
  tutup: vs20 == null ? null : 1000,
  ubahPct: ubah,
  vsMa20Pct: vs20,
  vsMa50Pct: 1,
  volRasio: 1,
);

OrbitSaham _saham(String kode, {DateTime? t0, double? vs20 = 3, String? sek}) {
  final awal = t0 ?? DateTime.utc(2026, 11, 20);
  return OrbitSaham(
    kode: kode,
    sektorId: sek,
    hari: [
      for (var k = 0; k < jumlahHariOrbit; k++)
        _hari(awal.subtract(Duration(days: k)), vs20: vs20),
    ],
  );
}

class _Repo implements OrbitRepository {
  _Repo(this.hasil);
  final Future<OrbitSnapshot> Function() hasil;
  @override
  Future<OrbitSnapshot> baca() => hasil();
}

OrbitSnapshot _data({List<OrbitSaham>? saham, DateTime? t0}) => OrbitSnapshot(
  matahari: _saham('IHSG', t0: t0),
  sektor: const [
    OrbitSektor(id: 'G', nama: 'Keuangan', urut: 7),
    OrbitSektor(id: 'A', nama: 'Energi', urut: 1),
  ],
  saham:
      saham ??
      [
        _saham('BBCA', sek: 'G'),
        _saham('BBRI', sek: 'G'),
        _saham('ADRO', sek: 'A'),
      ],
);

List<Override> _override(Future<OrbitSnapshot> Function() hasil) => <Override>[
  orbitRepositoryProvider.overrideWithValue(_Repo(hasil)),
  daftarUniverseProvider.overrideWith((ref) async => const []),
  kategoriBrokerProvider.overrideWith(
    (ref) async => <String, KategoriBroker>{},
  ),
];

ProviderContainer _wadah(Future<OrbitSnapshot> Function() hasil) {
  final c = ProviderContainer(overrides: _override(hasil));
  addTearDown(c.dispose);
  return c;
}

Future<ProviderContainer> _siap([OrbitSnapshot? d]) async {
  final c = _wadah(() async => d ?? _data());
  await c.read(orbitSnapshotProvider.future);
  return c;
}

void _jalan(OrbitGerak g, [int n = 400]) {
  for (var i = 0; i < n; i++) {
    g.langkah(1 / 60);
  }
}

void main() {
  group('status Orbit (lima keadaan)', () {
    final acuan = DateTime.utc(2026, 11, 20);

    test('segar: semua saham punya data dan tanggal sama dengan acuan', () {
      expect(statusOrbit(_data(), acuan), FreshnessStatus.segar);
    });

    test('sebagian: ada saham tanpa data hari ini', () {
      final d = _data(saham: [_saham('BBCA'), _saham('GOTO', vs20: null)]);
      expect(statusOrbit(d, acuan), FreshnessStatus.sebagian);
      expect(d.belumAdaDataPada(0), 1);
    });

    test('basi: data tertinggal dari acuan IHSG', () {
      final t = DateTime.utc(2026, 11, 17);
      final d = OrbitSnapshot(
        matahari: _saham('IHSG', t0: t),
        saham: [_saham('BBCA', t0: t)],
        sektor: const [],
      );
      expect(statusOrbit(d, acuan), FreshnessStatus.basi);
    });

    test('kosong: tanpa saham', () {
      expect(statusOrbit(OrbitSnapshot.kosong, acuan), FreshnessStatus.kosong);
      final matahariSaja = OrbitSnapshot(
        matahari: _saham('IHSG'),
        saham: const [],
        sektor: const [],
      );
      expect(statusOrbit(matahariSaja, acuan), FreshnessStatus.kosong);
    });

    test('acuan belum diketahui: tidak dianggap basi', () {
      expect(statusOrbit(_data(), null), FreshnessStatus.segar);
    });
  });

  group('snapshot dan galat', () {
    test('gagal baca B tidak menggagalkan Orbit', () async {
      final c = ProviderContainer(
        overrides: <Override>[
          orbitRepositoryProvider.overrideWithValue(_Repo(() async => _data())),
          daftarUniverseProvider.overrideWith(
            (ref) async => throw StateError('universe gagal'),
          ),
          kategoriBrokerProvider.overrideWith(
            (ref) async => <String, KategoriBroker>{},
          ),
        ],
      );
      addTearDown(c.dispose);
      final d = await c.read(orbitSnapshotProvider.future);
      expect(d.saham.every((s) => !s.adaB), isTrue);
      expect(d.saham, hasLength(3));
    });

    test('saham universe yang tidak ada di data harian dihitung (luarData)', () async {
      final c = ProviderContainer(
        overrides: <Override>[
          orbitRepositoryProvider.overrideWithValue(_Repo(() async => _data())),
          daftarUniverseProvider.overrideWith(
            (ref) async => const [
              BarisUniverse(kode: 'BBCA'),
              BarisUniverse(kode: 'AALI'),
              BarisUniverse(kode: 'HMSP'),
            ],
          ),
          kategoriBrokerProvider.overrideWith(
            (ref) async => <String, KategoriBroker>{},
          ),
        ],
      );
      addTearDown(c.dispose);
      final d = await c.read(orbitSnapshotProvider.future);
      expect(d.luarData, ['AALI', 'HMSP']);
      expect(d.saham, hasLength(3));
    });

    test('data harian gagal dibaca: galat (bukan kosong diam-diam)', () async {
      final c = _wadah(() async => throw StateError('gagal'));
      await expectLater(
        c.read(orbitSnapshotProvider.future),
        throwsA(isA<StateError>()),
      );
      expect(c.read(orbitSnapshotProvider).hasError, isTrue);
    });
  });

  group('perintah', () {
    test('pilih saham: terpilih, auto mati, terbang zoom 1,6', () async {
      final c = await _siap();
      final gerak = c.read(orbitGerakProvider);
      c.read(orbitProvider.notifier).pilih('BBCA');
      expect(c.read(orbitProvider).terpilih, 'BBCA');
      expect(c.read(orbitProvider).auto, isFalse);
      expect(gerak.terbang, isTrue);
      _jalan(gerak);
      expect(gerak.terbang, isFalse);
      expect(gerak.kamera.zoom, closeTo(1.6, 1e-9));
      expect(gerak.kamera.fokus.panjang, greaterThan(100));
    });

    test('pilih IHSG: fokus 0 dan zoom 1', () async {
      final c = await _siap();
      final gerak = c.read(orbitGerakProvider);
      final n = c.read(orbitProvider.notifier);
      n.pilih('BBCA');
      _jalan(gerak);
      n.pilih(kodeIhsgOrbit);
      _jalan(gerak);
      expect(gerak.kamera.fokus, Vec3.nol);
      expect(gerak.kamera.zoom, 1);
    });

    test(
      'cari persis memilih dan terbang; sebagian hanya meredupkan',
      () async {
        final c = await _siap();
        final n = c.read(orbitProvider.notifier);
        n.cari('bb');
        expect(c.read(orbitProvider).query, 'BB');
        expect(c.read(orbitProvider).terpilih, kodeIhsgOrbit);
        n.cari('bbca');
        expect(c.read(orbitProvider).terpilih, 'BBCA');
        expect(c.read(orbitGerakProvider).terbang, isTrue);
      },
    );

    test('sektor: pilih terbang zoom 1,3; pilih lagi reset', () async {
      final c = await _siap();
      final gerak = c.read(orbitGerakProvider);
      final n = c.read(orbitProvider.notifier);
      n.pilihSektor('G');
      expect(c.read(orbitProvider).sektorId, 'G');
      _jalan(gerak);
      expect(gerak.kamera.zoom, closeTo(1.3, 1e-9));
      n.pilihSektor('G');
      expect(c.read(orbitProvider).sektorId, isNull);
      _jalan(gerak);
      expect(gerak.kamera.fokus, Vec3.nol);
      expect(gerak.kamera.zoom, 1);
    });

    test('atur ulang mengembalikan semuanya', () async {
      final c = await _siap();
      final n = c.read(orbitProvider.notifier);
      n.pilih('BBCA');
      n.setFilter(FilterOrbit.b);
      n.cari('BB');
      n.pilihSektor('A');
      n.setHari(4);
      n.togglePisah();
      n.putar(0.5);
      n.aturUlang();
      final s = c.read(orbitProvider);
      expect(s.terpilih, kodeIhsgOrbit);
      expect(s.filter, FilterOrbit.semua);
      expect(s.query, '');
      expect(s.sektorId, isNull);
      expect(s.hariKe, 0);
      expect(s.pisah, isFalse);
      expect(s.auto, isTrue);
      final g = c.read(orbitGerakProvider);
      expect(g.kamera.yaw, yawAwal);
      expect(g.kamera.pitch, pitchAwal);
      expect(g.kamera.zoom, 1);
      expect(g.pisah, 0);
    });

    test(
      'reduce-motion: auto mati dan tidak menyala lagi; terbang langsung',
      () async {
        final c = await _siap();
        final n = c.read(orbitProvider.notifier);
        n.kurangiGerak(true);
        expect(c.read(orbitProvider).auto, isFalse);
        n.toggleAuto();
        expect(c.read(orbitProvider).auto, isFalse);
        n.aturUlang();
        expect(c.read(orbitProvider).auto, isFalse);
        n.pilih('BBCA');
        expect(c.read(orbitGerakProvider).terbang, isFalse);
        expect(c.read(orbitGerakProvider).kamera.zoom, closeTo(1.6, 1e-9));
      },
    );
  });

  group('time scrub dan putar ulang', () {
    test('setHari menjepit 0..10 dan menandai REPLAY', () async {
      final c = await _siap();
      final n = c.read(orbitProvider.notifier);
      n.setHari(99);
      expect(c.read(orbitProvider).hariKe, 10);
      n.setHari(-3);
      expect(c.read(orbitProvider).hariKe, 0);
      expect(c.read(orbitProvider).replay, isFalse);
      n.setHari(3);
      expect(c.read(orbitProvider).replay, isTrue);
    });

    testWidgets('putar ulang: hari ke-10 menuju hari ini, 600 ms per hari', (
      t,
    ) async {
      final c = ProviderContainer(overrides: _override(() async => _data()));
      addTearDown(c.dispose);
      final n = c.read(orbitProvider.notifier);
      Future<void> maju(int ms) => t.pump(Duration(milliseconds: ms));
      n.togglePutarUlang();
      expect(c.read(orbitProvider).hariKe, 10);
      expect(c.read(orbitProvider).sedangPutarUlang, isTrue);
      await maju(600);
      expect(c.read(orbitProvider).hariKe, 9);
      await maju(600 * 8);
      expect(c.read(orbitProvider).hariKe, 1);
      await maju(600);
      expect(c.read(orbitProvider).hariKe, 0);
      expect(c.read(orbitProvider).sedangPutarUlang, isFalse);
      // Jeda di tengah jalan.
      n.togglePutarUlang();
      await maju(1200);
      n.togglePutarUlang();
      expect(c.read(orbitProvider).sedangPutarUlang, isFalse);
      final k = c.read(orbitProvider).hariKe;
      await maju(3000);
      expect(c.read(orbitProvider).hariKe, k);
    });

    test('menggeser slider menghentikan putar ulang', () async {
      final c = await _siap();
      final n = c.read(orbitProvider.notifier);
      n.togglePutarUlang();
      expect(c.read(orbitProvider).sedangPutarUlang, isTrue);
      n.setHari(5);
      expect(c.read(orbitProvider).sedangPutarUlang, isFalse);
      expect(c.read(orbitProvider).hariKe, 5);
    });
  });
}

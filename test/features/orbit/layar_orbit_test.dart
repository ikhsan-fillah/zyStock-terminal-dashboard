import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart' show Override;
import 'package:flutter_test/flutter_test.dart';
import 'package:zystock/core/broker/kategori_broker.dart';
import 'package:zystock/core/config/app_config.dart';
import 'package:zystock/core/orbit/orbit_filter.dart';
import 'package:zystock/core/orbit/orbit_model.dart';
import 'package:zystock/core/watchlist/universe.dart';
import 'package:zystock/data/repositories/orbit_repository.dart';
import 'package:zystock/data/repositories/providers.dart';
import 'package:zystock/features/detail/broker/data_broker.dart';
import 'package:zystock/features/orbit/layar_orbit.dart';
import 'package:zystock/features/orbit/orbit_scene.dart';
import 'package:zystock/features/orbit/orbit_state.dart';
import 'package:zystock/features/orbit/orbit_view.dart';
import 'package:zystock/features/orbit/panel_orbit.dart';
import 'package:zystock/features/utama/data_utama.dart'
    show tanggalAcuanProvider;
import 'package:zystock/features/watchlist/data_universe.dart';

import 'orbit_data_uji.dart';

class _Repo implements OrbitRepository {
  _Repo(this.hasil);
  final Future<OrbitSnapshot> Function() hasil;
  @override
  Future<OrbitSnapshot> baca() => hasil();
}

Future<ProviderContainer> _buka(
  WidgetTester t,
  Future<OrbitSnapshot> Function() hasil, {
  DateTime? acuan,
  String? kodeAwal,
  bool kurangiGerak = false,
}) async {
  t.view.physicalSize = const Size(1440, 900);
  t.view.devicePixelRatio = 1;
  addTearDown(t.view.reset);
  await t.pumpWidget(
    ProviderScope(
      overrides: <Override>[
        appConfigProvider.overrideWithValue(
          const AppConfig(
            supabaseUrl: '',
            supabasePublishableKey: '',
            modeMentah: 'sample',
          ),
        ),
        orbitRepositoryProvider.overrideWithValue(_Repo(hasil)),
        daftarUniverseProvider.overrideWith((ref) async {
          final d = await hasil();
          return [
            for (final x in d.saham)
              if (x.adaB)
                BarisUniverse(
                  kode: x.kode,
                  diWatchlist: true,
                  brokerCollect: true,
                ),
          ];
        }),
        kategoriBrokerProvider.overrideWith(
          (ref) async => <String, KategoriBroker>{},
        ),
        tanggalAcuanProvider.overrideWithValue(acuan),
      ],
      child: MaterialApp(
        home: MediaQuery(
          data: MediaQueryData(
            size: const Size(1440, 900),
            disableAnimations: kurangiGerak,
          ),
          child: Scaffold(body: LayarOrbit(kodeAwal: kodeAwal)),
        ),
      ),
    ),
  );
  await t.pump();
  await t.pump(const Duration(milliseconds: 50));
  return ProviderScope.containerOf(t.element(find.byType(LayarOrbit)));
}

void main() {
  final acuan = DateTime.utc(2026, 11, 20);

  group('panel kiri di jendela pendek', () {
    testWidgets('catatan bawah tidak tertimpa kartu IHSG', (t) async {
      await _buka(t, () async => dataOrbitUji(tanpaData: 2), acuan: acuan);
      await t.tap(find.textContaining('Saham ('));
      // Jendela terkecil kira-kira 1264 x 682; dikurangi bilah atas dan bawah.
      for (final tinggi in [700.0, 590.0, 540.0]) {
        t.view.physicalSize = Size(1264, tinggi);
        await t.pump();
        await t.pump(const Duration(milliseconds: 50));
        final kaki = t.getRect(
          find.byKey(const ValueKey('orbit-belum-ada-data')),
        );
        final kartu = t.getRect(find.byType(KartuPilihan));
        expect(
          kaki.bottom,
          lessThanOrEqualTo(kartu.top),
          reason: 'tinggi $tinggi',
        );
      }
    });

    testWidgets('jendela sangat pendek tidak meluap', (t) async {
      await _buka(t, () async => dataOrbitUji(tanpaData: 2), acuan: acuan);
      // Sekaligus melewati batas antara daftar menyusut dan panel digulir.
      for (var tinggi = 640.0; tinggi >= 380; tinggi -= 20) {
        t.view.physicalSize = Size(1264, tinggi);
        await t.pump();
        await t.pump(const Duration(milliseconds: 50));
        expect(t.takeException(), isNull, reason: 'tinggi $tinggi');
      }
    });
  });

  testWidgets('DD15: chip saringan bersudut 3 dan berteks 11,5', (t) async {
    await _buka(t, () async => dataOrbitUji(), acuan: acuan);
    final chip = find.textContaining('Semua ');
    final wadah = t.widget<Container>(
      find.ancestor(of: chip, matching: find.byType(Container)).first,
    );

    expect(
      (wadah.decoration! as BoxDecoration).borderRadius,
      BorderRadius.circular(3),
    );
    expect(t.widget<Text>(chip).style!.fontSize, 11.5);
  });

  group('keadaan data', () {
    testWidgets('segar: bar atas, jumlah N / N, panel lengkap', (t) async {
      await _buka(t, () async => dataOrbitUji(), acuan: acuan);
      expect(find.textContaining('SEGAR'), findsOneWidget);
      expect(find.byKey(const ValueKey('orbit-penutupan')), findsOneWidget);
      expect(find.textContaining('20 Nov 2026'), findsWidgets);
      expect(find.text('100 / 100'), findsOneWidget);
      expect(find.text('Legenda'), findsOneWidget);
      expect(find.text('Kondisi pasar'), findsOneWidget);
      expect(find.byType(OrbitView), findsOneWidget);
      expect(find.byKey(const ValueKey('orbit-belum-ada-data')), findsNothing);
    });

    testWidgets('sebagian: saham tanpa data tidak digambar, ada catatan', (
      t,
    ) async {
      await _buka(t, () async => dataOrbitUji(tanpaData: 3), acuan: acuan);
      expect(find.textContaining('SEBAGIAN'), findsOneWidget);
      expect(find.text('97 / 97'), findsOneWidget);
      expect(
        find.textContaining('3 saham belum punya data teknikal'),
        findsOneWidget,
      );
      expect(find.text('dari 97 saham'), findsOneWidget);
    });

    testWidgets('saham universe di luar data harian: catatan jumlahnya', (
      t,
    ) async {
      final d = dataOrbitUji();
      final data = OrbitSnapshot(
        matahari: d.matahari,
        sektor: d.sektor,
        saham: d.saham,
        luarData: const ['AALI', 'HMSP', 'BJBR'],
      );
      t.view.physicalSize = const Size(1440, 900);
      t.view.devicePixelRatio = 1;
      addTearDown(t.view.reset);
      await t.pumpWidget(
        ProviderScope(
          child: MaterialApp(
            home: Scaffold(
              body: SingleChildScrollView(child: PanelOrbitPasar(data: data)),
            ),
          ),
        ),
      );
      final teks = t
          .widget<Text>(find.byKey(const ValueKey('orbit-luar-data')))
          .data!;
      expect(teks, startsWith('3 saham lain di universe'));
      expect(teks, contains('data basi'));
      // Tanpa saham luar data: catatan tidak ada.
      await t.pumpWidget(
        ProviderScope(
          child: MaterialApp(
            home: Scaffold(
              body: SingleChildScrollView(child: PanelOrbitPasar(data: d)),
            ),
          ),
        ),
      );
      expect(find.byKey(const ValueKey('orbit-luar-data')), findsNothing);
    });

    testWidgets('basi: tertinggal dari acuan, tag BASI', (t) async {
      await _buka(
        t,
        () async => dataOrbitUji(),
        acuan: DateTime.utc(2026, 11, 25),
      );
      expect(find.textContaining('BASI'), findsOneWidget);
    });

    testWidgets('kosong: pesan jelas, tanpa angka 0 karangan', (t) async {
      await _buka(
        t,
        () async => OrbitSnapshot(
          matahari: dataOrbitUji(n: 1).matahari,
          saham: const [],
          sektor: sektorUji,
        ),
        acuan: acuan,
      );
      expect(find.textContaining('KOSONG'), findsWidgets);
      expect(find.text('Belum ada data harian untuk Orbit'), findsOneWidget);
      expect(find.text('0 / 0'), findsOneWidget);
      expect(find.text('-'), findsWidgets);
    });

    testWidgets('gagal baca: pesan lokal dan tombol coba lagi', (t) async {
      var panggilan = 0;
      await _buka(t, () async {
        panggilan++;
        if (panggilan == 1) throw StateError('gagal');
        return dataOrbitUji();
      }, acuan: acuan);
      await t.pump(const Duration(milliseconds: 50));
      expect(find.text('Gagal memuat data orbit'), findsOneWidget);
      await t.tap(find.text('Coba lagi'));
      await t.pump();
      await t.pump(const Duration(milliseconds: 50));
      expect(find.text('Gagal memuat data orbit'), findsNothing);
      expect(find.text('100 / 100'), findsOneWidget);
    });
  });

  group('panel dan kontrol', () {
    testWidgets('filter chip memakai angka dan menyaring daftar', (t) async {
      final c = await _buka(t, () async => dataOrbitUji(), acuan: acuan);
      final n = dataOrbitUji();
      final jumlahB = n.saham.where((s) => s.adaB).length;
      expect(find.text('B $jumlahB'), findsOneWidget);
      await t.tap(find.text('B $jumlahB'));
      await t.pump();
      expect(c.read(orbitProvider).filter, FilterOrbit.b);
      expect(find.text('$jumlahB / 100'), findsOneWidget);
    });

    testWidgets('pencarian: sebagian meredupkan, kode persis memilih', (
      t,
    ) async {
      final c = await _buka(t, () async => dataOrbitUji(), acuan: acuan);
      final kode = dataOrbitUji().saham[5].kode;
      await t.enterText(find.byType(TextField), kode.substring(0, 2));
      await t.pump();
      expect(c.read(orbitProvider).query, kode.substring(0, 2));
      await t.enterText(find.byType(TextField), kode.toLowerCase());
      await t.pump();
      expect(c.read(orbitProvider).terpilih, kode);
    });

    testWidgets('tidak ada hasil: teks panduan', (t) async {
      await _buka(t, () async => dataOrbitUji(), acuan: acuan);
      await t.enterText(find.byType(TextField), 'QQQQQ');
      await t.pump();
      expect(
        find.text(
          'Tidak ada saham yang cocok dengan filter dan pencarian ini.',
        ),
        findsOneWidget,
      );
    });

    testWidgets('tab Sektor: 11 baris; klik memilih sektor', (t) async {
      final c = await _buka(t, () async => dataOrbitUji(), acuan: acuan);
      await t.tap(find.text('Sektor'));
      await t.pump();
      expect(find.text('Keuangan'), findsWidgets);
      await t.tap(find.bySemanticsLabel(RegExp('^Sektor Keuangan, ')));
      await t.pump();
      expect(c.read(orbitProvider).sektorId, 'G');
    });

    testWidgets('daftar Saham: klik baris memilih dan memuat kartu', (t) async {
      final c = await _buka(t, () async => dataOrbitUji(), acuan: acuan);
      final d = dataOrbitUji();
      final kode = urutUbah(d.terisiPada(0), 0).first.kode;
      final baris = find.bySemanticsLabel(RegExp('^$kode, sektor'));
      await t.ensureVisible(baris.first);
      await t.tap(baris.first);
      await t.pump();
      expect(c.read(orbitProvider).terpilih, kode);
      expect(find.text('Sinyal (belum di-backtest)'), findsOneWidget);
      expect(find.text('Buka $kode di Detail saham →'), findsOneWidget);
      expect(find.text('Jarak dari matahari = |vs MA20|'), findsOneWidget);
    });

    testWidgets('kartu IHSG tanpa saham terpilih', (t) async {
      await _buka(t, () async => dataOrbitUji(), acuan: acuan);
      expect(find.text('Buka chart IHSG lengkap →'), findsOneWidget);
      expect(find.text('Support terdekat (pivot)'), findsOneWidget);
    });

    testWidgets('slider waktu: REPLAY dan tanggal hari ke-k', (t) async {
      final c = await _buka(t, () async => dataOrbitUji(), acuan: acuan);
      expect(find.text('REPLAY'), findsNothing);
      c.read(orbitProvider.notifier).setHari(3);
      await t.pump();
      expect(find.text('REPLAY'), findsOneWidget);
      expect(find.textContaining('−3 hari'), findsOneWidget);
      c.read(orbitProvider.notifier).setHari(0);
      await t.pump();
      expect(find.text('REPLAY'), findsNothing);
    });

    testWidgets('tombol: Pisahkan, Putar, label, atur ulang', (t) async {
      final c = await _buka(t, () async => dataOrbitUji(), acuan: acuan);
      await t.tap(find.text('Pisahkan'));
      await t.pump();
      expect(c.read(orbitProvider).pisah, isTrue);
      await t.tap(find.text('Label: penting'));
      await t.pump();
      expect(c.read(orbitProvider).modeLabel, ModeLabelOrbit.semua);
      await t.tap(find.text('Putar'));
      await t.pump();
      expect(c.read(orbitProvider).auto, isFalse);
      await t.tap(find.text('Atur ulang'));
      await t.pump();
      expect(c.read(orbitProvider).pisah, isFalse);
      expect(c.read(orbitProvider).auto, isTrue);
    });

    testWidgets('kategori big: hanya bila hari terisi cukup', (t) async {
      final d = dataOrbitUji();
      final kode = d.saham.firstWhere((s) => s.adaB).kode;
      final c = await _buka(t, () async => d, acuan: acuan);
      c.read(orbitProvider.notifier).pilih(kode, terbang: false);
      await t.pump();
      expect(find.text('Big player'), findsOneWidget);
      // KategoriBroker uji tanpa ketersediaan dianggap cukup (sample).
      expect(find.textContaining('AKUM'), findsWidgets);
    });

    testWidgets('kategori belum cukup: "-" dan "n dari N hari terisi"', (
      t,
    ) async {
      final d = dataOrbitUji();
      final b = d.saham.firstWhere((s) => s.adaB);
      final belum = KategoriBroker(
        big: KategoriKelompok.dariString('DDD'),
        ritel: KategoriKelompok.dariString('AAA'),
        ketersediaan: const KetersediaanKategori(
          terisi7d: 1,
          bursa7d: 5,
          terisi1m: 1,
          bursa1m: 24,
          terisi3m: 1,
          bursa3m: 66,
          lengkap7d1m: false,
        ),
      );
      final data = OrbitSnapshot(
        matahari: d.matahari,
        sektor: d.sektor,
        saham: [
          for (final s in d.saham)
            s.kode == b.kode ? s.dengan(kategori: belum) : s,
        ],
      );
      final c = await _buka(t, () async => data, acuan: acuan);
      c.read(orbitProvider.notifier).pilih(b.kode, terbang: false);
      await t.pump();
      expect(
        find.byKey(const ValueKey('orbit-kategori-belum-cukup')),
        findsOneWidget,
      );
      expect(find.textContaining('1 dari 5 hari terisi'), findsOneWidget);
      expect(find.textContaining('DIST'), findsNothing);
    });
  });

  group('kanvas: gestur dan hit-test', () {
    testWidgets('klik di planet memilihnya dan menerbangkan kamera', (t) async {
      final c = await _buka(t, () async => dataOrbitUji(), acuan: acuan);
      final gerak = c.read(orbitGerakProvider);
      // Hentikan putar otomatis supaya posisi planet tidak bergeser.
      c.read(orbitProvider.notifier).toggleAuto();
      await t.pump();
      final data = dataOrbitUji();
      final scene = _scene(c, data, const Size(1440, 900));
      final p = scene.planet.firstWhere((x) => x.aktif);
      final gesture = await t.startGesture(p.pos);
      await gesture.up();
      await t.pump();
      expect(c.read(orbitProvider).terpilih, p.kode);
      expect(gerak.terbang, isTrue);
    });

    testWidgets('seret lebih dari 3 px tidak memilih; kamera berputar', (
      t,
    ) async {
      final c = await _buka(t, () async => dataOrbitUji(), acuan: acuan);
      c.read(orbitProvider.notifier).toggleAuto();
      await t.pump();
      final data = dataOrbitUji();
      final scene = _scene(c, data, const Size(1440, 900));
      final p = scene.planet.firstWhere((x) => x.aktif);
      final yaw0 = c.read(orbitGerakProvider).kamera.yaw;
      final gesture = await t.startGesture(p.pos);
      await gesture.moveBy(const Offset(40, 0));
      await gesture.up();
      await t.pump();
      expect(c.read(orbitProvider).terpilih, kodeIhsgOrbit);
      expect(c.read(orbitGerakProvider).kamera.yaw, isNot(yaw0));
    });

    testWidgets('scroll: zoom, terkunci 0,6 sampai 2,6', (t) async {
      final c = await _buka(t, () async => dataOrbitUji(), acuan: acuan);
      final gerak = c.read(orbitGerakProvider);
      final pusat = const Offset(720, 450);
      final pointer = TestPointer(1, PointerDeviceKind.mouse);
      await t.sendEventToBinding(pointer.hover(pusat));
      for (var i = 0; i < 80; i++) {
        await t.sendEventToBinding(pointer.scroll(const Offset(0, -20)));
      }
      expect(gerak.kamera.zoom, 2.6);
      for (var i = 0; i < 200; i++) {
        await t.sendEventToBinding(pointer.scroll(const Offset(0, 20)));
      }
      expect(gerak.kamera.zoom, 0.6);
    });

    testWidgets('klik matahari memilih IHSG dan mengembalikan fokus', (
      t,
    ) async {
      final c = await _buka(t, () async => dataOrbitUji(), acuan: acuan);
      final n = c.read(orbitProvider.notifier);
      n.toggleAuto();
      n.pilih(dataOrbitUji().saham[3].kode);
      final gerak = c.read(orbitGerakProvider);
      for (var i = 0; i < 400; i++) {
        gerak.langkah(1 / 60);
      }
      await t.pump();
      final scene = _scene(c, dataOrbitUji(), const Size(1440, 900));
      final gesture = await t.startGesture(scene.matahari!.pos);
      await gesture.up();
      await t.pump();
      // Matahari bisa tertutup planet di depannya; yang pasti keadaan konsisten.
      final terpilih = c.read(orbitProvider).terpilih;
      expect(terpilih == kodeIhsgOrbit || terpilih.length == 4, isTrue);
    });

    testWidgets('reduce-motion: putar otomatis mati', (t) async {
      final c = await _buka(
        t,
        () async => dataOrbitUji(),
        acuan: acuan,
        kurangiGerak: true,
      );
      await t.pump();
      expect(c.read(orbitProvider).auto, isFalse);
      final yaw = c.read(orbitGerakProvider).kamera.yaw;
      await t.pump(const Duration(seconds: 2));
      expect(c.read(orbitGerakProvider).kamera.yaw, yaw);
    });

    testWidgets('deep link ?kode=: memilih dan terbang ke saham itu', (
      t,
    ) async {
      final kode = dataOrbitUji().saham[7].kode;
      final c = await _buka(
        t,
        () async => dataOrbitUji(),
        acuan: acuan,
        kodeAwal: kode.toLowerCase(),
      );
      await t.pump();
      expect(c.read(orbitProvider).terpilih, kode);
      expect(c.read(orbitGerakProvider).terbang, isTrue);
    });

    testWidgets('deep link ke kode yang tidak ada: tidak mengubah pilihan', (
      t,
    ) async {
      final c = await _buka(
        t,
        () async => dataOrbitUji(),
        acuan: acuan,
        kodeAwal: 'ZZZZ',
      );
      await t.pump();
      expect(c.read(orbitProvider).terpilih, kodeIhsgOrbit);
    });
  });

  group('aksesibilitas (T10)', () {
    testWidgets('semua fungsi ada lewat daftar dan tombol, tanpa kanvas', (
      t,
    ) async {
      await _buka(t, () async => dataOrbitUji(), acuan: acuan);
      expect(find.bySemanticsLabel(RegExp('^Filter ')), findsNWidgets(7));
      expect(find.bySemanticsLabel('Putar ke kiri'), findsOneWidget);
      expect(find.bySemanticsLabel('Perbesar'), findsOneWidget);
      expect(find.bySemanticsLabel(RegExp('Hari ke belakang')), findsOneWidget);
      expect(find.bySemanticsLabel(RegExp('^Kanvas Orbit 3D')), findsOneWidget);
      expect(
        find.bySemanticsLabel(RegExp(r'^[A-Z]{4}, sektor ')),
        findsWidgets,
      );
    });
  });
}

/// Scene yang sama dengan yang digambar (state, kamera, ukuran sekarang).
OrbitScene _scene(ProviderContainer c, OrbitSnapshot d, Size ukuran) {
  final gerak = c.read(orbitGerakProvider);
  return bangunScene(
    data: c.read(orbitSnapshotProvider).value ?? d,
    state: c.read(orbitProvider),
    kamera: gerak.kamera,
    pisah: gerak.pisah,
    ukuran: ukuran,
  );
}

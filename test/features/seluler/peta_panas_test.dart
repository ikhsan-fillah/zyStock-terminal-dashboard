import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:zystock/bersama/saham_terpilih.dart';
import 'package:zystock/core/seluler/peta_panas.dart';
import 'package:zystock/core/status/freshness_status.dart';
import 'package:zystock/features/seluler/data_peta_panas.dart';
import 'package:zystock/features/seluler/data_tab_ihsg.dart';
import 'package:zystock/features/seluler/layar_peta_panas.dart';
import 'package:zystock/features/seluler/panel_peta_panas_ihsg.dart';
import 'package:zystock/features/seluler/rute_seluler.dart';
import 'package:zystock/ui/tema_seluler/kotak_peta_panas.dart';

KotakPeta _k(String kode, double? p, {bool saya = false, bool b = false}) =>
    KotakPeta(kode: kode, persen: p, watchlistSaya: saya, adaB: b);

final _kotak = [
  _k('BBCA', 1.2, saya: true, b: true),
  _k('BBRI', -2.4, saya: true),
  _k('TLKM', 0),
  _k('ASII', null),
  _k('GOTO', 6.1),
  _k('ADRO', -6.3, b: true),
  for (var i = 0; i < 12; i++)
    _k('X${String.fromCharCode(65 + i)}XX', i / 10 + 0.5),
];

Future<void> _pasangPanel(
  WidgetTester tester,
  List<KotakPeta> kotak, {
  bool redup = false,
  List<String>? dibuka,
}) async {
  tester.view.physicalSize = const Size(360, 1600);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  await tester.pumpWidget(
    ProviderScope(
      child: MaterialApp(
        home: Scaffold(
          body: SingleChildScrollView(
            child: IsiPetaPanas(
              kotak,
              redup: redup,
              onBuka: (k) => dibuka?.add(k),
              onSemua: () => dibuka?.add('SEMUA'),
            ),
          ),
        ),
      ),
    ),
  );
}

Future<GoRouter> _pasangLayar(
  WidgetTester tester,
  AsyncValue<DataPetaPanas> data, {
  double skala = 1,
}) async {
  tester.view.physicalSize = const Size(360, 800);
  tester.view.devicePixelRatio = 1;
  tester.platformDispatcher.textScaleFactorTestValue = skala;
  addTearDown(tester.view.reset);
  addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
  final router = GoRouter(
    initialLocation: rutPetaPanasSeluler,
    routes: [
      GoRoute(
        path: rutPetaPanasSeluler,
        builder: (_, _) => const Scaffold(body: LayarPetaPanas()),
      ),
      GoRoute(
        path: rutDetailSeluler,
        builder: (_, _) => const Scaffold(body: Text('LAYAR DETAIL')),
      ),
    ],
  );
  addTearDown(router.dispose);
  await tester.pumpWidget(
    ProviderScope(
      overrides: [
        dataPetaPanasProvider.overrideWithValue(data),
        // MP3: segmen daftar menyaring menurut kode, bukan penanda kotak.
        kodeWatchlistSayaProvider.overrideWithValue(
          const AsyncData(['BBCA', 'BBRI']),
        ),
      ],
      child: MaterialApp.router(routerConfig: router),
    ),
  );
  await tester.pump();
  return router;
}

AsyncValue<DataPetaPanas> _data({
  List<KotakPeta>? kotak,
  FreshnessStatus status = FreshnessStatus.segar,
}) => AsyncData((
  kotak: kotak ?? _kotak,
  tanggal: DateTime(2026, 12, 4),
  status: status,
  jam: null,
));

void main() {
  // Huruf asli HP: huruf uji jauh lebih lebar, sehingga segmen daftar
  // tersusun ke bawah dan tata letaknya bukan yang tampil di HP.
  setUpAll(() async {
    for (final (keluarga, berkas) in const [
      ('BricolageGrotesque', 'BricolageGrotesque-Variable.ttf'),
      ('PlusJakartaSans', 'PlusJakartaSans-Variable.ttf'),
    ]) {
      final isi = File('assets/fonts/seluler/$berkas').readAsBytesSync();
      await (FontLoader(
        keluarga,
      )..addFont(Future.value(ByteData.sublistView(isi)))).load();
    }
  });

  group('widget di tab IHSG', () {
    testWidgets('bar, delapan naik dan delapan turun terbesar, legenda', (
      tester,
    ) async {
      await _pasangPanel(tester, _kotak);
      expect(find.text('Naik 14'), findsOneWidget);
      expect(find.text('Datar 1'), findsOneWidget);
      expect(find.text('Turun 2'), findsOneWidget);
      // Satu saham tanpa data: ditulis terpisah, bukan dihitung datar.
      expect(find.text('Tanpa data 1'), findsOneWidget);
      expect(find.text('Naik terbesar'), findsOneWidget);
      expect(find.text('Turun terbesar'), findsOneWidget);
      // 8 kotak naik + 2 kotak turun.
      expect(find.byType(KotakPetaPanas), findsNWidgets(8 + 2));
      expect(find.text('Buka peta 18 saham'), findsOneWidget);
      expect(find.bySemanticsLabel(RegExp('^Skala warna')), findsOneWidget);
    });

    testWidgets('tanda dan label arah ikut ditulis, bukan hanya warna', (
      tester,
    ) async {
      await _pasangPanel(tester, _kotak);
      expect(find.text('+6,10%'), findsOneWidget);
      expect(find.text('−6,30%'), findsOneWidget);
      expect(find.bySemanticsLabel('GOTO, naik +6,10%'), findsOneWidget);
      expect(find.bySemanticsLabel('ADRO, turun −6,30%'), findsOneWidget);
    });

    testWidgets('daftar searah yang kosong ditulis, bukan dikosongkan', (
      tester,
    ) async {
      await _pasangPanel(tester, [_k('AAAA', 1), _k('BBBB', 2)]);
      expect(find.text('Tidak ada saham yang turun.'), findsOneWidget);
      expect(find.text('Datar 0'), findsOneWidget);
    });

    testWidgets('ketuk kotak membuka saham, tombol membuka layar penuh', (
      tester,
    ) async {
      final dibuka = <String>[];
      await _pasangPanel(tester, _kotak, dibuka: dibuka);
      await tester.tap(find.bySemanticsLabel('GOTO, naik +6,10%'));
      await tester.tap(find.text('Buka peta 18 saham'));
      expect(dibuka, ['GOTO', 'SEMUA']);
    });

    testWidgets('status basi: isi diredupkan', (tester) async {
      await _pasangPanel(tester, _kotak, redup: true);
      expect(
        tester.widget<Opacity>(find.byType(Opacity).first).opacity,
        lessThan(1),
      );
    });

    test('status tanpa angka punya kartu sendiri', () {
      expect(kartuKeadaanPeta(FreshnessStatus.kosong), isNotNull);
      expect(kartuKeadaanPeta(FreshnessStatus.dimatikan), isNotNull);
      expect(kartuKeadaanPeta(FreshnessStatus.segar), isNull);
      expect(kartuKeadaanPeta(FreshnessStatus.sebagian), isNull);
      expect(kartuKeadaanPeta(FreshnessStatus.basi), isNull);
    });
  });

  group('kotak', () {
    testWidgets('tanpa data: "-" dalam kotak putus-putus', (tester) async {
      await tester.pumpWidget(
        MaterialApp(home: Scaffold(body: KotakPetaPanas(_k('ASII', null)))),
      );
      expect(find.text('ASII'), findsOneWidget);
      expect(find.text('-'), findsOneWidget);
      expect(find.bySemanticsLabel('ASII, tidak ada data'), findsOneWidget);
    });

    testWidgets('nol sungguhan ditulis 0,00%, bukan "-"', (tester) async {
      await tester.pumpWidget(
        MaterialApp(home: Scaffold(body: KotakPetaPanas(_k('TLKM', 0)))),
      );
      expect(find.text('0,00%'), findsOneWidget);
      expect(find.bySemanticsLabel('TLKM, netral 0,00%'), findsOneWidget);
    });

    testWidgets('Watchlist saya berbingkai lavender 2,5 px', (tester) async {
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(body: KotakPetaPanas(_k('BBCA', 1, saya: true))),
        ),
      );
      final bentuk =
          tester
                  .widget<Material>(
                    find
                        .descendant(
                          of: find.byType(KotakPetaPanas),
                          matching: find.byType(Material),
                        )
                        .first,
                  )
                  .shape!
              as RoundedRectangleBorder;
      expect(bentuk.side.width, tebalBingkaiSaya);
      expect(bentuk.side.width, 2.5);
    });
  });

  group('layar lengkap', () {
    testWidgets('hero menghitung naik, datar, turun', (tester) async {
      await _pasangLayar(tester, _data());
      expect(find.text('Peta panas'), findsOneWidget);
      expect(find.text('18 saham, 4 Des'), findsOneWidget);
      // MP2: hero baru menulis yang belum ada di kalimat rinciannya.
      expect(find.textContaining('1 belum ada'), findsOneWidget);
    });

    testWidgets('urut bawaan naik ke turun; ganti ke Kode', (tester) async {
      await _pasangLayar(tester, _data());
      final kode = find.byType(KotakPetaPanas);
      expect(tester.widget<KotakPetaPanas>(kode.first).kotak.kode, 'GOTO');
      await tester.tap(find.text('Turun ke naik'));
      await tester.pump();
      expect(tester.widget<KotakPetaPanas>(kode.first).kotak.kode, 'ADRO');
      await tester.tap(find.text('Kode'));
      await tester.pump();
      expect(tester.widget<KotakPetaPanas>(kode.first).kotak.kode, 'ADRO');
    });

    testWidgets('filter Watchlist saya dan Saham B', (tester) async {
      await _pasangLayar(tester, _data());
      // Grid dibangun malas: layar ditinggikan supaya kedua ubin terbangun.
      tester.view.physicalSize = const Size(360, 1600);
      await tester.pump();
      // MP3: chip 'Watchlist saya' diganti segmen Watchlist.
      await tester.ensureVisible(find.textContaining(RegExp('^Watchlist')));
      await tester.tap(find.textContaining(RegExp('^Watchlist')));
      await tester.pump();
      expect(find.byType(KotakPetaPanas), findsNWidgets(2));
      // Baris chip bisa digeser; chip ketiga ada di luar layar 360 dp.
      await tester.ensureVisible(find.text('Saham B'));
      await tester.tap(find.text('Saham B'));
      await tester.pump();
      // MP3: chip menyaring di dalam daftar yang dipilih.
      expect(find.byType(KotakPetaPanas), findsOneWidget);
      await tester.ensureVisible(find.textContaining(RegExp('^Semua')).first);
      await tester.tap(find.textContaining(RegExp('^Semua')).first);
      await tester.pump();
      expect(find.byType(KotakPetaPanas), findsNWidgets(2));
      expect(find.text('ADRO'), findsOneWidget);
    });

    testWidgets('chip Sektor tidak bisa dipilih dan alasannya tertulis', (
      tester,
    ) async {
      await _pasangLayar(tester, _data());
      expect(find.text('Sektor, menunggu data sektor'), findsOneWidget);
      await tester.ensureVisible(find.text('Sektor, menunggu data sektor'));
      await tester.tap(find.text('Sektor, menunggu data sektor'));
      await tester.pump();
      expect(find.byType(KotakPetaPanas), findsWidgets);
    });

    testWidgets('cari kode memakai awalan; tanpa hasil ada penjelasan', (
      tester,
    ) async {
      await _pasangLayar(tester, _data());
      await tester.enterText(find.byType(TextField), 'bb');
      await tester.pump();
      expect(find.byType(KotakPetaPanas), findsNWidgets(2));
      await tester.enterText(find.byType(TextField), 'zz');
      await tester.pump();
      expect(find.byType(KotakPetaPanas), findsNothing);
      expect(find.text('Tidak ada saham'), findsOneWidget);
    });

    testWidgets('kotak tanpa data tampil "-" dan tetap bisa dilihat', (
      tester,
    ) async {
      await _pasangLayar(tester, _data());
      await tester.enterText(find.byType(TextField), 'asii');
      await tester.pump();
      expect(find.bySemanticsLabel('ASII, tidak ada data'), findsOneWidget);
    });

    testWidgets('ketuk kotak memilih saham dan membuka Detail', (tester) async {
      await _pasangLayar(tester, _data());
      // Hero dan segmen di atasnya: ubin digulir ke layar dulu.
      await tester.scrollUntilVisible(
        find.bySemanticsLabel('GOTO, naik +6,10%'),
        200,
        scrollable: find
            .descendant(
              of: find.byType(CustomScrollView),
              matching: find.byType(Scrollable),
            )
            .first,
      );
      await tester.ensureVisible(find.bySemanticsLabel('GOTO, naik +6,10%'));
      await tester.pumpAndSettle();
      await tester.tap(find.bySemanticsLabel('GOTO, naik +6,10%'));
      await tester.pumpAndSettle();
      expect(find.text('LAYAR DETAIL'), findsOneWidget);
    });

    testWidgets('dibangun malas: hanya kotak yang terlihat', (tester) async {
      final banyak = [for (var i = 0; i < 300; i++) _k('S${i}XX', i / 10)];
      await _pasangLayar(tester, _data(kotak: banyak));
      expect(find.byType(KotakPetaPanas).evaluate().length, lessThan(60));
    });

    for (final status in FreshnessStatus.values) {
      testWidgets('status ${status.name} punya tampilan', (tester) async {
        await _pasangLayar(tester, _data(status: status));
        expect(find.text('Peta panas'), findsOneWidget);
        final adaKartu =
            status == FreshnessStatus.kosong ||
            status == FreshnessStatus.dimatikan;
        expect(
          find.byType(KotakPetaPanas),
          adaKartu ? findsNothing : findsWidgets,
        );
        if (adaKartu) {
          expect(
            find.textContaining(
              status == FreshnessStatus.kosong ? 'belum tersedia' : 'dimatikan',
            ),
            findsOneWidget,
          );
        }
      });
    }

    testWidgets('memuat dan gagal', (tester) async {
      await _pasangLayar(tester, const AsyncLoading());
      expect(find.byType(KotakPetaPanas), findsNothing);
      await _pasangLayar(
        tester,
        const AsyncError<DataPetaPanas>('x', StackTrace.empty),
      );
      expect(find.text('Peta panas gagal dimuat.'), findsOneWidget);
    });

    for (final skala in [1.0, 1.3, 2.0]) {
      testWidgets('teks ${skala}x tanpa overflow', (tester) async {
        await _pasangLayar(tester, _data(), skala: skala);
        expect(tester.takeException(), isNull);
      });
    }
  });

  testWidgets('pilihan saham dicatat saat kotak diketuk', (tester) async {
    final router = await _pasangLayar(tester, _data());
    final wadah = ProviderScope.containerOf(
      tester.element(find.byType(LayarPetaPanas)),
    );
    // Hero dan segmen di atasnya: ubin digulir ke layar dulu.
    await tester.scrollUntilVisible(
      find.bySemanticsLabel('GOTO, naik +6,10%'),
      200,
      scrollable: find
          .descendant(
            of: find.byType(CustomScrollView),
            matching: find.byType(Scrollable),
          )
          .first,
    );
    await tester.ensureVisible(find.bySemanticsLabel('GOTO, naik +6,10%'));
    await tester.pumpAndSettle();
    await tester.tap(find.bySemanticsLabel('GOTO, naik +6,10%'));
    await tester.pumpAndSettle();
    expect(wadah.read(sahamTerpilihProvider), 'GOTO');
    expect(router.state.uri.path, rutDetailSeluler);
  });
}

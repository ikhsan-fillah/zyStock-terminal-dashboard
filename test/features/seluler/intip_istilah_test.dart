import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart' show Override;
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:zystock/bersama/saham_terpilih.dart';
import 'package:zystock/core/broker/kategori_broker.dart';
import 'package:zystock/core/orbit/orbit_model.dart';
import 'package:zystock/core/seluler/istilah.dart';
import 'package:zystock/core/seluler/peta_panas.dart';
import 'package:zystock/core/seluler/saring.dart';
import 'package:zystock/core/status/freshness_status.dart';
import 'package:zystock/features/seluler/data_intip.dart';
import 'package:zystock/features/seluler/data_tab_ihsg.dart';
import 'package:zystock/features/seluler/gerak_getar.dart';
import 'package:zystock/features/seluler/lembar_intip.dart';
import 'package:zystock/features/seluler/lembar_istilah.dart';
import 'package:zystock/features/seluler/panel_broker_summary_hp.dart';
import 'package:zystock/features/seluler/panel_peta_panas_ihsg.dart';
import 'package:zystock/features/seluler/panel_saring_ihsg.dart';
import 'package:zystock/features/seluler/panel_watchlist_ihsg.dart';
import 'package:zystock/features/seluler/rute_seluler.dart';
import 'package:zystock/ui/tema_seluler/kotak_peta_panas.dart';

KartuSaham _kartu({
  FreshnessStatus status = FreshnessStatus.segar,
  KategoriBroker? kategori,
  double? tutup = 9250,
  double? persen = 1.1,
}) => KartuSaham(
  kode: 'BBCA',
  status: status,
  tutup: tutup,
  persen: persen,
  deret: const [9000, 9100, 9250],
  kategori: kategori,
);

const _kategori = KategoriBroker(
  big: KategoriKelompok(
    d7: ArahKategori.akumulasi,
    m1: ArahKategori.akumulasi,
    m3: ArahKategori.kosong,
  ),
  ritel: KategoriKelompok(
    d7: ArahKategori.distribusi,
    m1: ArahKategori.distribusi,
    m3: ArahKategori.kosong,
  ),
);

List<Override> _data(
  KartuSaham k, {
  double? stoch = 45.2,
  List<String> saya = const ['BBCA'],
}) => [
  kartuSahamProvider('BBCA').overrideWithValue(k),
  stochSahamProvider('BBCA').overrideWithValue(AsyncData(stoch)),
  kodeWatchlistBrokerProvider.overrideWithValue(AsyncData(saya)),
];

Future<GoRouter> _pasang(
  WidgetTester tester,
  Widget isi, {
  required List<Override> overrides,
  double skala = 1,
  Size ukuran = const Size(360, 800),
}) async {
  tester.view.physicalSize = ukuran;
  tester.view.devicePixelRatio = 1;
  tester.platformDispatcher.textScaleFactorTestValue = skala;
  addTearDown(tester.view.reset);
  addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
  final router = GoRouter(
    initialLocation: '/uji',
    routes: [
      GoRoute(
        path: '/uji',
        builder: (_, _) => Scaffold(
          body: SingleChildScrollView(
            padding: const EdgeInsets.all(16),
            child: isi,
          ),
        ),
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
      overrides: overrides,
      child: MaterialApp.router(routerConfig: router),
    ),
  );
  await tester.pump();
  return router;
}

Future<void> _tekanLama(WidgetTester tester, Finder f) async {
  await tester.longPress(f);
  await tester.pumpAndSettle();
}

void main() {
  group('Intip dari kartu Watchlist saya', () {
    testWidgets('tekan lama membuka kartu berisi data yang ada', (
      tester,
    ) async {
      await _pasang(
        tester,
        const KartuSahamView('BBCA'),
        overrides: _data(_kartu(kategori: _kategori)),
      );
      expect(find.byType(IsiIntip), findsNothing);
      await _tekanLama(tester, find.byType(KartuSahamView));
      final intip = find.byType(IsiIntip);
      expect(intip, findsOneWidget);
      expect(
        find.descendant(of: intip, matching: find.text('BBCA')),
        findsOneWidget,
      );
      expect(
        find.descendant(of: intip, matching: find.text('9.250')),
        findsOne,
      );
      expect(
        find.descendant(of: intip, matching: find.text('BIG 7D')),
        findsOne,
      );
      expect(find.descendant(of: intip, matching: find.text('Akum')), findsOne);
      expect(find.descendant(of: intip, matching: find.text('Dist')), findsOne);
      expect(
        find.descendant(of: intip, matching: find.text('Stoch RSI 45,2')),
        findsOneWidget,
      );
      expect(
        find.descendant(of: intip, matching: find.text('◆ Netral')),
        findsOneWidget,
      );
      expect(
        find.descendant(of: intip, matching: find.text('Watchlist saya')),
        findsOneWidget,
      );
    });

    testWidgets('ketuk biasa tetap membuka Detail, bukan Intip', (
      tester,
    ) async {
      await _pasang(
        tester,
        const KartuSahamView('BBCA'),
        overrides: _data(_kartu(kategori: _kategori)),
      );
      await tester.tap(find.byType(KartuSahamView));
      await tester.pumpAndSettle();
      expect(find.byType(IsiIntip), findsNothing);
      expect(find.text('LAYAR DETAIL'), findsOneWidget);
    });

    testWidgets('Tutup, ketuk di luar kartu, dan tombol kembali menutup', (
      tester,
    ) async {
      await _pasang(
        tester,
        const KartuSahamView('BBCA'),
        overrides: _data(_kartu(kategori: _kategori)),
      );
      Future<void> buka() => _tekanLama(tester, find.byType(KartuSahamView));

      await buka();
      await tester.tap(find.text('Tutup'));
      await tester.pumpAndSettle();
      expect(find.byType(IsiIntip), findsNothing);

      // Tirai di atas kartu (IT4).
      await buka();
      await tester.tapAt(const Offset(180, 40));
      await tester.pumpAndSettle();
      expect(find.byType(IsiIntip), findsNothing);

      await buka();
      await tester.tapAt(const Offset(180, 780));
      await tester.pumpAndSettle();
      expect(find.byType(IsiIntip), findsNothing);

      await buka();
      await tester.binding.handlePopRoute();
      await tester.pumpAndSettle();
      expect(find.byType(IsiIntip), findsNothing);
    });

    testWidgets('Buka Detail menutup kartu, memilih saham, lalu navigasi', (
      tester,
    ) async {
      await _pasang(
        tester,
        const KartuSahamView('BBCA'),
        overrides: _data(_kartu(kategori: _kategori)),
      );
      await _tekanLama(tester, find.byType(KartuSahamView));
      await tester.tap(find.text('Buka Detail'));
      await tester.pumpAndSettle();
      expect(find.byType(IsiIntip), findsNothing);
      expect(find.text('LAYAR DETAIL'), findsOneWidget);
      final c = ProviderScope.containerOf(
        tester.element(find.text('LAYAR DETAIL')),
      );
      expect(c.read(sahamTerpilihProvider), 'BBCA');
    });

    Future<List<JenisGetar>> pasangGetar(WidgetTester tester) async {
      final getar = <JenisGetar>[];
      await _pasang(
        tester,
        const KartuSahamView('BBCA'),
        overrides: [
          ..._data(_kartu(kategori: _kategori)),
          getarProvider.overrideWithValue(getar.add),
        ],
      );
      return getar;
    }

    testWidgets('IT1: terbuka di 330 ms, belum di 310 ms, satu getar', (
      tester,
    ) async {
      final getar = await pasangGetar(tester);
      final jari = await tester.startGesture(
        tester.getCenter(find.byType(KartuSahamView)),
      );
      await tester.pump(const Duration(milliseconds: 310));
      expect(find.byType(IsiIntip), findsNothing);
      await tester.pump(const Duration(milliseconds: 20));
      await tester.pump();
      expect(find.byType(IsiIntip), findsOneWidget);
      expect(getar, [JenisGetar.jadi]);

      // Melepas jari tidak membuka Detail.
      await jari.up();
      await tester.pumpAndSettle();
      expect(find.byType(IsiIntip), findsOneWidget);
      expect(find.text('LAYAR DETAIL'), findsNothing);
      expect(getar, [JenisGetar.jadi]);
    });

    testWidgets('IT1: bergerak 9 px membatalkan', (tester) async {
      await pasangGetar(tester);
      final jari = await tester.startGesture(
        tester.getCenter(find.byType(KartuSahamView)),
      );
      await jari.moveBy(const Offset(9, 0));
      await tester.pump(const Duration(milliseconds: 600));
      expect(find.byType(IsiIntip), findsNothing);
      await jari.cancel();
    });

    testWidgets('IT2: mekar sebagai lingkaran dari titik sentuh', (
      tester,
    ) async {
      await pasangGetar(tester);
      final pojok =
          tester.getTopLeft(find.byType(KartuSahamView)) + const Offset(30, 10);
      final jari = await tester.startGesture(pojok);
      await tester.pump(const Duration(milliseconds: 330));
      await tester.pump(const Duration(milliseconds: 16));
      await tester.pump(const Duration(milliseconds: 60));

      final bingkai = find.byKey(kunciBingkaiIntip);
      final klip = tester.widget<ClipPath>(bingkai);
      final kotak = tester.renderObject<RenderBox>(bingkai);
      final bentuk = klip.clipper!.getClip(kotak.size);
      final jauh = Offset(kotak.size.width - 40, kotak.size.height - 40);
      expect(bentuk.contains(kotak.globalToLocal(pojok)), isTrue);
      expect(bentuk.contains(jauh), isFalse);

      await jari.up();
      await tester.pumpAndSettle();
      expect(
        tester
            .widget<ClipPath>(bingkai)
            .clipper!
            .getClip(kotak.size)
            .contains(jauh),
        isTrue,
      );
    });

    testWidgets('GD6: versi diam langsung tampil penuh dan langsung hilang', (
      tester,
    ) async {
      tester.platformDispatcher.accessibilityFeaturesTestValue =
          const FakeAccessibilityFeatures(disableAnimations: true);
      addTearDown(
        tester.platformDispatcher.clearAccessibilityFeaturesTestValue,
      );
      await pasangGetar(tester);
      await tester.longPress(find.byType(KartuSahamView));
      await tester.pump();

      final bingkai = find.byKey(kunciBingkaiIntip);
      final kotak = tester.renderObject<RenderBox>(bingkai);
      final bentuk = tester
          .widget<ClipPath>(bingkai)
          .clipper!
          .getClip(kotak.size);
      expect(
        bentuk.contains(Offset(kotak.size.width - 40, kotak.size.height - 40)),
        isTrue,
      );
      await tester.tap(find.text('Tutup'));
      await tester.pump();
      await tester.pump();
      expect(find.byType(IsiIntip), findsNothing);
    });

    testWidgets('data tidak ada ditulis "-", bukan 0', (tester) async {
      await _pasang(
        tester,
        const KartuSahamView('BBCA'),
        overrides: _data(
          _kartu(status: FreshnessStatus.kosong, tutup: null, persen: null),
          stoch: null,
          saya: const [],
        ),
      );
      await _tekanLama(tester, find.byType(KartuSahamView));
      final intip = find.byType(IsiIntip);
      expect(intip, findsOneWidget);
      expect(
        find.descendant(of: intip, matching: find.text('Stoch RSI -')),
        findsOneWidget,
      );
      expect(
        find.descendant(of: intip, matching: find.text('harga belum terambil')),
        findsOneWidget,
      );
      // BIG, RITEL, Analisa, dan garis 20 hari: semuanya "-".
      expect(
        find.descendant(of: intip, matching: find.text('-')),
        findsAtLeast(3),
      );
      expect(
        find.descendant(of: intip, matching: find.text('Akum')),
        findsNothing,
      );
      expect(
        find.descendant(of: intip, matching: find.text('Watchlist saya')),
        findsNothing,
      );
    });

    for (final status in FreshnessStatus.values) {
      testWidgets('status ${status.name} punya tampilan', (tester) async {
        await _pasang(
          tester,
          const KartuSahamView('BBCA'),
          overrides: _data(_kartu(status: status, kategori: _kategori)),
        );
        await _tekanLama(tester, find.byType(KartuSahamView));
        expect(find.byType(IsiIntip), findsOneWidget);
        expect(tester.takeException(), isNull);
      });
    }

    testWidgets('teks 200 persen tidak meluap', (tester) async {
      await _pasang(
        tester,
        const KartuSahamView('BBCA'),
        overrides: _data(_kartu(kategori: _kategori)),
        skala: 2,
      );
      await _tekanLama(tester, find.byType(KartuSahamView));
      expect(find.byType(IsiIntip), findsOneWidget);
      expect(tester.takeException(), isNull);
    });
  });

  group('Intip dari kotak Peta panas dan baris Saring saham', () {
    testWidgets('kotak Peta panas', (tester) async {
      await _pasang(
        tester,
        IsiPetaPanas(
          const [
            KotakPeta(
              kode: 'BBCA',
              persen: 1.2,
              watchlistSaya: true,
              adaB: true,
            ),
          ],
          redup: false,
          onBuka: (_) {},
          onSemua: () {},
        ),
        overrides: _data(_kartu(kategori: _kategori)),
      );
      await _tekanLama(tester, find.byType(KotakPetaPanas));
      expect(find.byType(IsiIntip), findsOneWidget);
      expect(
        find.descendant(
          of: find.byType(IsiIntip),
          matching: find.text('Stoch RSI 45,2'),
        ),
        findsOneWidget,
      );
    });

    testWidgets('baris daftar Saring saham', (tester) async {
      await _pasang(
        tester,
        DaftarSaham(
          [
            OrbitSaham(
              kode: 'BBCA',
              hari: [
                const OrbitHari(tutup: 9250, ubahPct: 1.1),
                for (var i = 1; i < jumlahHariOrbit; i++) null,
              ],
            ),
          ],
          pilihan: PilihanSaring.akum,
          onBuka: (_) {},
        ),
        overrides: _data(_kartu(kategori: _kategori)),
      );
      await _tekanLama(tester, find.text('BBCA'));
      expect(find.byType(IsiIntip), findsOneWidget);
    });
  });

  group('Penjelasan istilah', () {
    testWidgets('ikon info punya target sentuh 48 dp dan label', (
      tester,
    ) async {
      final semantik = tester.ensureSemantics();
      await _pasang(
        tester,
        const TombolInfoIstilah(Istilah.probUp),
        overrides: const [],
      );
      final ukuran = tester.getSize(find.byType(TombolInfoIstilah));
      expect(ukuran.width, greaterThanOrEqualTo(48));
      expect(ukuran.height, greaterThanOrEqualTo(48));
      expect(find.bySemanticsLabel('Penjelasan prob_up'), findsOneWidget);
      semantik.dispose();
    });

    testWidgets('ketuk membuka istilah yang benar di atas', (tester) async {
      await _pasang(
        tester,
        const TombolInfoIstilah(Istilah.probUp),
        overrides: const [],
      );
      await tester.tap(find.byType(TombolInfoIstilah));
      await tester.pumpAndSettle();
      expect(find.byType(LembarIstilah), findsOneWidget);
      expect(find.text('prob_up'), findsOneWidget);
      expect(find.textContaining('base_rate sekitar 0,27'), findsOneWidget);
      expect(find.text('Istilah lain'), findsOneWidget);
      // Istilah yang diketuk tidak diulang di daftar "lain".
      expect(find.text('Stoch RSI'), findsOneWidget);
    });

    testWidgets('istilah lain bisa dibuka dan ditutup', (tester) async {
      await _pasang(
        tester,
        const TombolInfoIstilah(Istilah.probUp),
        overrides: const [],
      );
      await tester.tap(find.byType(TombolInfoIstilah));
      await tester.pumpAndSettle();
      final teksSahamB = find.textContaining('data broker hariannya');
      expect(teksSahamB, findsNothing);
      await tester.ensureVisible(find.text('Saham B'));
      await tester.tap(find.text('Saham B'));
      await tester.pumpAndSettle();
      expect(teksSahamB, findsOneWidget);
      await tester.tap(find.text('Saham B'));
      await tester.pumpAndSettle();
      expect(teksSahamB, findsNothing);
    });

    testWidgets('Stoch RSI menampilkan tiga zona', (tester) async {
      await _pasang(
        tester,
        const TombolInfoIstilah(Istilah.stochRsi),
        overrides: const [],
      );
      await tester.tap(find.byType(TombolInfoIstilah));
      await tester.pumpAndSettle();
      expect(find.text('jenuh jual'), findsOneWidget);
      expect(find.text('◆ netral'), findsOneWidget);
      expect(find.text('jenuh beli'), findsOneWidget);
    });

    testWidgets('baris istilah di Saring saham membuka Akum dan Dist', (
      tester,
    ) async {
      await _pasang(
        tester,
        const BarisIstilah([Istilah.akumDist, Istilah.sahamB]),
        overrides: const [],
      );
      await tester.tap(find.text('Saham B'));
      await tester.pumpAndSettle();
      expect(find.byType(LembarIstilah), findsOneWidget);
      expect(find.textContaining('data broker hariannya'), findsOneWidget);
    });

    testWidgets('JudulBroker menaruh ikon info di samping judul', (
      tester,
    ) async {
      await _pasang(
        tester,
        const JudulBroker('Sinyal ML', istilah: Istilah.probUp),
        overrides: const [],
      );
      expect(find.byType(TombolInfoIstilah), findsOneWidget);
      await _pasang(
        tester,
        const JudulBroker('Sinyal ML'),
        overrides: const [],
      );
      expect(find.byType(TombolInfoIstilah), findsNothing);
    });

    testWidgets('pembungkus kartu menaruh ikon di luar semantik kartu', (
      tester,
    ) async {
      final semantik = tester.ensureSemantics();
      await _pasang(
        tester,
        DenganInfoIstilah(
          istilah: Istilah.rr,
          child: Semantics(
            container: true,
            label: 'Kartu R R',
            excludeSemantics: true,
            child: const SizedBox(height: 80, child: Text('isi')),
          ),
        ),
        overrides: const [],
      );
      expect(find.bySemanticsLabel('Penjelasan R : R'), findsOneWidget);
      semantik.dispose();
    });
  });
}

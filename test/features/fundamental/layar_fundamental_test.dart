import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:zystock/features/watchlist/data_universe.dart';
import 'package:zystock/ui/komponen/zy_panel.dart';
import 'package:zystock/app.dart';
import 'package:zystock/core/config/app_config.dart';
import 'package:zystock/core/fundamental/fundamental_calc.dart';
import 'package:zystock/core/fundamental/fundamental_format.dart';
import 'package:zystock/core/status/freshness_status.dart';
import 'package:zystock/data/repositories/fundamental_repository_contoh.dart';
import 'package:zystock/data/repositories/providers.dart';
import 'package:zystock/data/repositories/watchlist_repository_contoh.dart';
import 'package:zystock/features/fundamental/data_fundamental.dart';
import 'package:zystock/features/fundamental/layar_fundamental.dart';
import 'package:zystock/features/fundamental/panel_status_fundamental.dart';
import 'package:zystock/bersama/saham_terpilih.dart';
import 'package:zystock/features/shell/tab_halaman.dart';

import '../shell/fake_harga.dart';

class _Terpilih extends SahamTerpilihNotifier {
  _Terpilih(this.kode);

  final String kode;

  @override
  String build() => kode;
}

Future<ProviderContainer> _buka(
  WidgetTester tester, {
  List<String> berB = const ['BBCA', 'CUAN', 'DOOH', 'MMIX'],
  String terpilih = 'BBCA',
  Size ukuran = const Size(1440, 1600),
  bool aktif = true,
  bool tanpaDaftar = false,
}) async {
  tester.view.physicalSize = ukuran;
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  final watchlist = WatchlistRepositoryContoh();
  for (final k in berB) {
    await watchlist.ubahBroker(k, nilai: true);
  }
  await tester.pumpWidget(
    ProviderScope(
      overrides: [
        appConfigProvider.overrideWithValue(
          const AppConfig(
            supabaseUrl: '',
            supabasePublishableKey: '',
            modeMentah: 'sample',
          ),
        ),
        hargaRepositoryProvider.overrideWithValue(const HargaTiruan()),
        watchlistRepositoryProvider.overrideWithValue(watchlist),
        sahamTerpilihProvider.overrideWith(() => _Terpilih(terpilih)),
        fundamentalAktifProvider.overrideWithValue(aktif),
        if (tanpaDaftar)
          daftarUniverseProvider.overrideWith((ref) async => const []),
      ],
      child: const ZyStockApp(),
    ),
  );
  await tester.pumpAndSettle();
  await tester.tap(
    find.descendant(
      of: find.byType(TabHalaman),
      matching: find.text('Fundamental'),
    ),
  );
  await tester.pumpAndSettle();
  return ProviderScope.containerOf(
    tester.element(find.byType(LayarFundamental)),
  );
}

String _kpi(WidgetTester tester, String label) =>
    tester.widget<Text>(find.byKey(ValueKey('kpi-$label'))).data!;

const _semuaKpi = [
  'PER (TTM)',
  'PBV',
  'ROE (TTM)',
  'Kapitalisasi',
  'Free float',
  'Dividend yield',
];

Future<void> _pilih(WidgetTester tester, String kode) async {
  await tester.tap(find.byKey(ValueKey('chip-fund-$kode')));
  await tester.pumpAndSettle();
}

void main() {
  testWidgets('DD14: judul panel Fundamental 35', (tester) async {
    await _buka(tester);
    final panel = tester.widgetList<ZyPanel>(find.byType(ZyPanel)).toList();
    expect(panel, isNotEmpty);
    for (final p in panel) {
      expect(p.tinggiJudul, 35, reason: p.judul);
    }
  });

  group('navigasi', () {
    testWidgets('tab Fundamental aktif, urutan tetap, tanpa DITUNDA', (
      tester,
    ) async {
      await _buka(tester);
      expect(find.byType(LayarFundamental), findsOneWidget);
      expect(
        find.descendant(
          of: find.byType(TabHalaman),
          matching: find.text('DITUNDA'),
        ),
        findsNothing,
      );
      final x = [
        for (final t in [
          'IHSG',
          'Detail saham',
          'Analisa swing',
          'Berita',
          'Fundamental',
          'Orbit',
        ])
          tester
              .getTopLeft(
                find
                    .descendant(
                      of: find.byType(TabHalaman),
                      matching: find.text(t),
                    )
                    .first, // 'IHSG' juga tertulis di kelompok Saham.
              )
              .dx,
      ];
      expect(x, [...x]..sort());
    });
  });

  group('chip saham', () {
    testWidgets('hanya saham ber-B; memilih mengubah saham terpilih', (
      tester,
    ) async {
      final wadah = await _buka(tester, berB: ['CUAN', 'BBCA']);
      expect(find.byKey(const ValueKey('chip-fund-BBCA')), findsOneWidget);
      expect(find.byKey(const ValueKey('chip-fund-CUAN')), findsOneWidget);
      expect(find.byKey(const ValueKey('chip-fund-DOOH')), findsNothing);
      await _pilih(tester, 'CUAN');
      expect(wadah.read(sahamTerpilihProvider), 'CUAN');
    });

    testWidgets('saham terpilih bukan ber-B: ditampilkan, chip ditambah', (
      tester,
    ) async {
      final wadah = await _buka(tester, berB: ['CUAN'], terpilih: 'TLKM');
      expect(find.byKey(const ValueKey('chip-fund-CUAN')), findsOneWidget);
      expect(find.byKey(const ValueKey('chip-fund-TLKM')), findsOneWidget);
      expect(_kpi(tester, 'Dividend yield'), '-');
      expect(wadah.read(sahamTerpilihProvider), 'TLKM');
    });

    testWidgets('IHSG terpilih tanpa saham ber-B: ajakan memilih', (
      tester,
    ) async {
      // DD41: IHSG hanya bertahan bila tidak ada saham yang bisa dipakai.
      await _buka(tester, berB: const [], terpilih: '^JKSE', tanpaDaftar: true);
      expect(
        find.bySemanticsLabel(RegExp('Belum ada saham bertanda B')),
        findsOneWidget,
      );
      expect(find.byKey(const ValueKey('kpi-PBV')), findsNothing);
    });
  });

  group('isi', () {
    testWidgets('KPI sama dengan rumus core pada harga terakhir', (
      tester,
    ) async {
      await _buka(tester);
      final s = (await const FundamentalRepositoryContoh().baca(
        'BBCA',
      )).snapshot!;
      final close = (await const HargaTiruan().bar('BBCA')).last.close;
      expect(
        _kpi(tester, 'PER (TTM)'),
        teksRasio(hitungPer(close, s.epsTtm)),
      );
      expect(
        _kpi(tester, 'Kapitalisasi'),
        teksKapitalisasi(hitungKapitalisasi(close, s.sahamBeredar)),
      );
      expect(
        _kpi(tester, 'Dividend yield'),
        teksPersenPecahan(hitungYield(close, s.dividenTtm)),
      );
      expect(find.textContaining('dihitung dari penutupan'), findsOneWidget);
    });

    testWidgets('EPS negatif: PER "-", dividen tidak ada "-", tanpa penanda', (
      tester,
    ) async {
      await _buka(tester);
      await _pilih(tester, 'MMIX');
      expect(_kpi(tester, 'PER (TTM)'), '-');
      expect(_kpi(tester, 'Dividend yield'), '-');
      expect(find.text('laba 12 bulan negatif'), findsOneWidget);
      expect(find.byKey(const ValueKey('penanda-PER (TTM)')), findsNothing);
      expect(find.byKey(const ValueKey('penanda-PBV')), findsOneWidget);
    });

    testWidgets('dividen nol ditulis 0,00%', (tester) async {
      await _buka(tester);
      await _pilih(tester, 'CUAN');
      expect(_kpi(tester, 'Dividend yield'), '0,00%');
    });

    testWidgets('daftar pemegang BBCA bisa digulir', (tester) async {
      await _buka(tester);
      expect(find.text('Pemegang >1% · 9'), findsOneWidget);
      final daftar = find.byKey(const ValueKey('daftar-pemegang'));
      final gulir = tester.state<ScrollableState>(
        find.descendant(of: daftar, matching: find.byType(Scrollable)),
      );
      expect(gulir.position.viewportDimension, greaterThan(0));
      expect(find.textContaining('satuan belum dipastikan'), findsOneWidget);
    });

    testWidgets('strip: periode, umur, catatan terbuka', (tester) async {
      await _buka(tester);
      expect(
        find.text('Periode Keystats: Q3 2026 (2026-Q3) · Profile: Okt 2026'),
        findsOneWidget,
      );
      expect(
        find.textContaining('Keystats 3 hari lalu · Profile 18 hari lalu'),
        findsOneWidget,
      );
      expect(find.textContaining('1. DER dan dividen'), findsOneWidget);
    });
  });

  group('lima status', () {
    testWidgets('saham tanpa data: "-" semua, bukan 0', (tester) async {
      await _buka(tester);
      await _pilih(tester, 'DOOH');
      for (final k in _semuaKpi) {
        expect(_kpi(tester, k), '-', reason: k);
      }
      expect(find.text(pesanTanpaFundamental), findsOneWidget);
      expect(find.textContaining('KOSONG'), findsWidgets);
      expect(find.byKey(const ValueKey('daftar-pemegang')), findsNothing);
    });

    testWidgets('simulasi tiap status tanpa galat', (tester) async {
      final wadah = await _buka(tester);
      for (final s in FreshnessStatus.values) {
        wadah.read(paksaFundamentalProvider.notifier).paksa(s);
        await tester.pumpAndSettle();
        expect(find.textContaining(s.label), findsWidgets, reason: s.name);
        expect(tester.takeException(), isNull, reason: s.name);
        final tanpa =
            s == FreshnessStatus.kosong || s == FreshnessStatus.dimatikan;
        expect(
          find.byKey(const ValueKey('daftar-pemegang')),
          tanpa ? findsNothing : findsOneWidget,
          reason: s.name,
        );
        expect(_kpi(tester, 'PBV') == '-', tanpa, reason: s.name);
      }
    });

    testWidgets('dimatikan lewat konfigurasi', (tester) async {
      await _buka(tester, aktif: false);
      expect(find.textContaining('DIMATIKAN'), findsWidgets);
      expect(_kpi(tester, 'PBV'), '-');
    });
  });

  group('lebar jendela', () {
    for (final ukuran in const [Size(1440, 900), Size(1280, 700)]) {
      testWidgets('tidak overflow pada ${ukuran.width.toInt()}', (
        tester,
      ) async {
        await _buka(tester, ukuran: ukuran);
        expect(tester.takeException(), isNull);
        await _pilih(tester, 'MMIX');
        expect(tester.takeException(), isNull);
      });
    }
  });
}

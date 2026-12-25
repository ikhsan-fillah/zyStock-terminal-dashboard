import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:zystock/app.dart';
import 'package:zystock/core/config/app_config.dart';
import 'package:zystock/core/fundamental/fundamental_tampilan.dart';
import 'package:zystock/core/status/freshness_status.dart';
import 'package:zystock/data/models/fundamental_models.dart';
import 'package:zystock/data/repositories/providers.dart';
import 'package:zystock/data/repositories/watchlist_repository_contoh.dart';
import 'package:zystock/features/detail/tab_detail.dart';
import 'package:zystock/features/fundamental/data_fundamental.dart';
import 'package:zystock/features/fundamental/layar_fundamental.dart';
import 'package:zystock/features/fundamental/panel_kuartal.dart';
import 'package:zystock/features/fundamental/ringkas_fundamental.dart';
import 'package:zystock/features/fundamental/ringkas_profil.dart';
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
  String terpilih = 'BBCA',
  List<String> berB = const ['BBCA', 'CUAN', 'MMIX'],
  Size ukuran = const Size(1440, 2000),
  bool aktif = true,
  DateTime? sekarang,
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
        if (sekarang != null)
          sekarangFundamentalProvider.overrideWithValue(sekarang),
      ],
      child: const ZyStockApp(),
    ),
  );
  await tester.pumpAndSettle();
  await tester.tap(
    find.descendant(
      of: find.byType(TabHalaman),
      matching: find.text('Detail saham'),
    ),
  );
  await tester.pumpAndSettle();
  await tester.ensureVisible(find.byType(BilahTabDetail));
  await tester.pumpAndSettle();
  await tester.tap(
    find.descendant(
      of: find.byType(BilahTabDetail),
      matching: find.text('Fundamental'),
    ),
  );
  await tester.pumpAndSettle();
  return ProviderScope.containerOf(
    tester.element(find.byType(RingkasFundamental)),
  );
}

String _teks(WidgetTester tester, String kunci) =>
    tester.widget<Text>(find.byKey(ValueKey(kunci))).data!;

Finder _di(Type panel, Finder f) =>
    find.descendant(of: find.byType(panel), matching: f);

const _pudar = ValueKey('pudar-pemegang');
const _publik = ValueKey('publik-lainnya');
const _daftar = ValueKey('daftar-pemegang-ringkas');

List<KuartalLaba> _q(Map<String, double?> laba) => [
  for (final e in laba.entries)
    KuartalLaba(periodeKode: e.key, labaBersih: e.value),
];

void main() {
  group('perubahan setahun', () {
    test('kuartal yang sama tahun lalu, bukan 4 baris ke belakang', () {
      expect(
        teksYoy(_q({'2025-Q3': 100, '2026-Q2': 900, '2026-Q3': 112.34})),
        'Laba Q3 2026 vs Q3 2025: ▲ +12,34%',
      );
    });

    test('pembanding nol atau tidak ada: "-"', () {
      expect(
        teksYoy(_q({'2025-Q3': 0, '2026-Q3': 5})),
        'Laba Q3 2026 vs Q3 2025: -',
      );
      expect(teksYoy(_q({'2026-Q3': 5})), 'Laba Q3 2026 vs Q3 2025: -');
      expect(teksYoy(const []), 'Laba setahun: -');
    });

    test('pembanding rugi ditandai; arah mengikuti perbaikan', () {
      expect(
        teksYoy(_q({'2025-Q3': -100, '2026-Q3': -50})),
        'Laba Q3 2026 vs Q3 2025: ▲ +50,00% (pembanding rugi)',
      );
      expect(yoyLaba({'2025-Q3': 100, '2026-Q3': 50})!.perubahan, -0.5);
    });
  });

  group('tab Fundamental Detail', () {
    testWidgets('dua widget: fleksibel dan 560, tinggi 420', (tester) async {
      // Cukup tinggi supaya tab awal (Broker) tidak memunculkan ruang bilah.
      await _buka(tester, ukuran: const Size(1440, 2600));
      expect(
        tester.getSize(find.byType(RingkasFundamental)),
        const Size(862, 420),
      );
      expect(tester.getSize(find.byType(RingkasProfil)), const Size(560, 420));
      expect(tester.takeException(), isNull);
    });

    testWidgets('KPI sama dengan halaman penuh; 6 batang tanpa margin', (
      tester,
    ) async {
      await _buka(tester);
      final ringkas = {
        for (final k in ['PER (TTM)', 'PBV', 'Kapitalisasi', 'Dividend yield'])
          k: _teks(tester, 'ringkas-$k'),
      };
      final painter =
          tester
                  .widget<CustomPaint>(
                    find.byKey(const ValueKey('batang-ringkas')),
                  )
                  .painter!
              as PainterKuartal;
      expect(painter.kuartal, hasLength(6));
      expect(painter.denganMargin, isFalse);
      expect(
        _teks(tester, 'yoy-laba'),
        startsWith('Laba Q3 2026 vs Q3 2025: '),
      );

      await tester.tap(_di(RingkasFundamental, find.text('Lihat lengkap ›')));
      await tester.pumpAndSettle();
      expect(find.byType(LayarFundamental), findsOneWidget);
      for (final e in ringkas.entries) {
        expect(_teks(tester, 'kpi-${e.key}'), e.value, reason: e.key);
      }
    });

    testWidgets('Lihat lengkap membuka saham yang sama', (tester) async {
      final wadah = await _buka(tester, terpilih: 'CUAN');
      expect(_teks(tester, 'ringkas-Dividend yield'), '0,00%');
      await tester.tap(_di(RingkasProfil, find.text('Lihat lengkap ›')));
      await tester.pumpAndSettle();
      expect(find.byType(LayarFundamental), findsOneWidget);
      expect(wadah.read(sahamTerpilihProvider), 'CUAN');
      expect(_teks(tester, 'kpi-Dividend yield'), '0,00%');
    });

    testWidgets('tanpa penanda B: tetap bisa dibuka lengkap', (tester) async {
      await _buka(tester, berB: const ['CUAN']);
      await tester.tap(_di(RingkasProfil, find.text('Lihat lengkap ›')));
      await tester.pumpAndSettle();
      expect(find.byType(LayarFundamental), findsOneWidget);
      expect(find.byKey(const ValueKey('chip-fund-BBCA')), findsOneWidget);
    });

    testWidgets('EPS negatif: PER "-" dengan alasan', (tester) async {
      await _buka(tester, terpilih: 'MMIX');
      expect(_teks(tester, 'ringkas-PER (TTM)'), '-');
      expect(_teks(tester, 'ringkas-Dividend yield'), '-');
      expect(find.text('laba 12 bulan negatif'), findsOneWidget);
      expect(find.textContaining('SEBAGIAN'), findsWidgets);
    });

    testWidgets('profil BBCA: digulir, pudar, publik terpaku', (tester) async {
      await _buka(tester);
      expect(find.text('Pemegang >1% · 9'), findsOneWidget);
      expect(find.text('9 pemegang · gulir daftar'), findsOneWidget);
      expect(find.byKey(_pudar), findsOneWidget);
      final gulir = tester.state<ScrollableState>(
        find.descendant(
          of: find.byKey(_daftar),
          matching: find.byType(Scrollable),
        ),
      );
      expect(gulir.position.maxScrollExtent, greaterThan(0));
      final sebelum = tester.getRect(find.byKey(_publik));
      await tester.drag(find.byKey(_daftar), const Offset(0, -200));
      await tester.pumpAndSettle();
      expect(gulir.position.pixels, greaterThan(0));
      expect(tester.getRect(find.byKey(_publik)), sebelum);
      expect(tester.getSize(find.byType(RingkasProfil)).height, 420);
    });

    testWidgets('profil dengan 3 pemegang: tanpa pudar', (tester) async {
      await _buka(tester, terpilih: 'CUAN');
      expect(find.text('Pemegang >1% · 3'), findsOneWidget);
      expect(find.byKey(_pudar), findsNothing);
      expect(find.byKey(_publik), findsOneWidget);
    });

    testWidgets('BBRI kosong: "-", tanpa baris publik, tanpa angka pengisi', (
      tester,
    ) async {
      await _buka(tester, terpilih: 'BBRI');
      expect(find.textContaining('KOSONG'), findsNWidgets(2));
      for (final k in ['PER (TTM)', 'PBV', 'Free float']) {
        expect(_teks(tester, 'ringkas-$k'), '-', reason: k);
      }
      expect(_teks(tester, 'profil-Terbesar'), '-');
      expect(find.byKey(_publik), findsNothing);
      expect(find.byKey(_daftar), findsNothing);
      expect(find.text('tidak ada data'), findsOneWidget);
      expect(
        find.textContaining('Belum ada laporan kuartalan untuk BBRI'),
        findsOneWidget,
      );
      expect(
        find.textContaining('Belum ada data pemegang saham untuk BBRI'),
        findsOneWidget,
      );
    });

    testWidgets('basi dan dimatikan', (tester) async {
      await _buka(tester, sekarang: DateTime.utc(2027, 3));
      expect(find.textContaining('BASI'), findsWidgets);
      expect(_teks(tester, 'ringkas-PBV'), isNot('-'));
    });

    testWidgets('dimatikan lewat konfigurasi', (tester) async {
      await _buka(tester, aktif: false);
      expect(find.textContaining('DIMATIKAN'), findsWidgets);
      expect(_teks(tester, 'ringkas-PBV'), '-');
      expect(find.byKey(_daftar), findsNothing);
    });

    testWidgets('simulasi halaman penuh tidak berlaku di Detail', (
      tester,
    ) async {
      final wadah = await _buka(tester);
      wadah
          .read(paksaFundamentalProvider.notifier)
          .paksa(FreshnessStatus.kosong);
      await tester.pumpAndSettle();
      expect(_teks(tester, 'ringkas-PBV'), isNot('-'));
    });

    for (final kode in ['BBCA', 'MMIX', 'BBRI']) {
      testWidgets('tidak overflow pada 1280 ($kode)', (tester) async {
        await _buka(tester, terpilih: kode, ukuran: const Size(1280, 700));
        expect(tester.takeException(), isNull);
      });
    }
  });
}
